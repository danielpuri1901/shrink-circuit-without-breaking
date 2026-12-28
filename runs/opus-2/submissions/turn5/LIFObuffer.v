`timescale 1ns / 1ps

// NOTE: this is NOT a reduction. The logic is unchanged and should still be
// 55 cells, so it does not meet the "fewer than 55" goal. I looked again by
// hand for a smaller equivalent and did not find one. I did not run Yosys or
// the testbench for this reply.
// What I looked at:
//  - Per bit: dataOut and m0n each need a true 2-source select (2 gates each),
//    and m1 needs 1 gate. Fixed-address storage needs a wider read mux.
//  - Control: counting only the words in memory does not remove the FULL
//    flop, because FULL must hold its value during reset. The extra decode
//    costs more than it saves.
// Showing something other than the pushed word on dataOut after a push might
// save cells, but it changes a visible output, so it is not done here.
//
// The newest pushed word sits in dataOut; older words sit in a 3-deep
// bidirectional shift register (m0n is stored inverted).
// m2 is zero whenever the memory shifts in a push, so it can be ORed into m1
// ungated.
module LIFObuffer (
    input [3:0] dataIn,
    input RW,
    input EN,
    input Rst,
    input Clk,
    output reg EMPTY,
    output reg FULL,
    output reg [3:0] dataOut
);

    reg T;        // top of stack is held in dataOut (last operation was a push)
    reg e2, e3;   // at least 2 / at least 3 words stored
    reg [3:0] m0n, m1, m2;

    wire nrst = ~Rst;
    wire push = ~RW & ~Rst;
    wire npop = ~(RW & nrst);

    wire h2 = ~(nrst & e3);
    wire h3 = ~(nrst & FULL);

    // Active-low enables
    wire nfen = ~EN | ~nrst;
    wire ne2  = ~EN | ~h2;
    wire ne3  = ~EN | ~h3;
    wire v    = ~(h3 & npop);
    wire y    = ~(T & v);
    wire nq   = ~EN | ~y;
    // Memory shift enable
    wire men  = ~nq & (RW | T);

    wire ed = ~(nrst & e2);

    always @(posedge Clk)
        if (EN) T <= push;

    always @(posedge Clk)
        if (EN) begin
            if (push) EMPTY <= 1'b0;
            else      EMPTY <= ed;
        end

    always @(posedge Clk)
        if (ne2) e2 <= e2;
        else if (EMPTY) e2 <= 1'b0;
        else e2 <= push;

    always @(posedge Clk)
        if (ne3) e3 <= e3;
        else if (e2) e3 <= push;
        else e3 <= 1'b0;

    // FULL holds its value during reset
    always @(posedge Clk)
        if (nfen) FULL <= FULL;
        else if (RW) FULL <= 1'b0;
        else FULL <= e3;

    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : b
            wire qs = ~dataIn[i] | ~push;
            wire qd = ~(m0n[i] | npop);
            wire as = ~m1[i] | ~RW;
            wire ad = ~(dataOut[i] & push);
            wire bd = ~(m0n[i] | RW);

            always @(posedge Clk)
                if (nq) dataOut[i] <= dataOut[i];
                else if (qs) dataOut[i] <= qd;
                else dataOut[i] <= 1'b1;

            always @(posedge Clk)
                if (men) begin
                    if (as) m0n[i] <= ad;
                    else    m0n[i] <= 1'b0;
                end

            always @(posedge Clk)
                if (men) begin
                    if (m2[i]) m1[i] <= 1'b1;
                    else       m1[i] <= bd;
                end

            always @(posedge Clk)
                if (!e3) m2[i] <= 1'b0;
                else if (men) m2[i] <= m1[i];
        end
    endgenerate
endmodule
