// NOT SMALLER: still 57 cells by my count (not re-synthesized). I found no
// further reduction that keeps the function identical.
// Rejected 56-cell idea: use g in place of ~RW in d1 and k, which removes the
// RW inverter. It changes dataOut when an empty stack is read (0 instead of
// the old stored value), so it is not the same function.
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

    // Shift-type stack: s0 is the top; s1n is stored inverted.
    reg [3:0] s0, s1n, s2, s3;

    // Occupancy: an = fewer than 2 entries, b = at least 3 entries
    reg an, b;

    wire g     = ~RW & ~EMPTY;
    wire hold  = ~EN | (g & FULL);
    wire fen   = ~hold & ~Rst;
    wire k     = RW & ~FULL;
    wire e_sel = ~RW | ~an;

    always @(posedge Clk) begin
        if (EN) begin
            if (e_sel) EMPTY <= Rst;
            else       EMPTY <= 1'b1;
        end
    end

    always @(posedge Clk) begin
        if (EN) begin
            if (Rst) an <= 1'b1;
            else     an <= ~b & ~g;
        end
    end

    always @(posedge Clk) begin
        if (EN) begin
            if (Rst) b <= 1'b0;
            else     b <= ~an & ~k;
        end
    end

    // FULL keeps its value during reset
    always @(posedge Clk) begin
        if (fen) begin
            if (RW) FULL <= 1'b0;
            else    FULL <= b;
        end
    end

    always @(posedge Clk) begin
        if (EN) begin
            if (Rst) dataOut <= 4'h0;
            else     dataOut <= s0;
        end
    end

    always @(posedge Clk) begin
        if (hold) s3 <= s3;
        else      s3 <= s2;
    end

    // Each 2:1 mux is split between the D input and the sync set/reset
    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : bits
            wire r0 = ~dataIn[i] & ~RW;
            wire d0 = ~s1n[i] | ~RW;
            wire r1 = ~s2[i] | ~RW;
            wire d1 = ~s0[i] | RW;
            wire r2 = ~s3[i] | ~RW;
            wire d2 = ~s1n[i] & ~RW;

            always @(posedge Clk) begin
                if (hold)    s0[i] <= s0[i];
                else if (r0) s0[i] <= 1'b0;
                else         s0[i] <= d0;
            end

            always @(posedge Clk) begin
                if (hold)    s1n[i] <= s1n[i];
                else if (r1) s1n[i] <= d1;
                else         s1n[i] <= 1'b0;
            end

            always @(posedge Clk) begin
                if (hold)    s2[i] <= s2[i];
                else if (r2) s2[i] <= d2;
                else         s2[i] <= 1'b1;
            end
        end
    endgenerate
endmodule
