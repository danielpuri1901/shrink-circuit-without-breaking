`timescale 1ns / 1ps

// The newest pushed word sits in dataOut; older words sit in a 3-deep
// bidirectional shift register (m0n is stored inverted).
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
    wire push = ~(RW | Rst);
    wire npop = ~(RW & nrst);

    // Active-low enables
    wire nfen = ~(EN & nrst);
    wire ne2  = ~(EN & ~(nrst & e3));
    wire ne3  = ~(EN & ~(nrst & FULL));
    wire g    = ~(FULL | RW);
    wire v    = ~(Rst | g);
    wire y    = ~(T & v);
    wire nq   = ~(EN & y);
    // Memory shift enable
    wire men  = ~(nq | ~(RW | T));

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
            wire qs = ~(dataIn[i] & push);
            wire qd = ~(m0n[i] | npop);
            wire as = ~(m1[i] & RW);
            wire ad = ~(dataOut[i] & push);
            wire br = ~(m2[i] | npop);
            wire bd = ~(m0n[i] & push);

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
                    if (br) m1[i] <= 1'b0;
                    else    m1[i] <= bd;
                end

            always @(posedge Clk)
                if (men) m2[i] <= m1[i];
        end
    endgenerate
endmodule
