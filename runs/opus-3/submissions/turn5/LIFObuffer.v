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

    // Shift-type stack: s0 is the top; s1n, s2n and s3n are stored inverted.
    // s3n is all ones unless the stack is full, so on a push it cannot
    // disturb s2n and needs no gating with RW.
    reg [3:0] s0, s1n, s2n, s3n;

    // Occupancy: an = fewer than 2 entries, b = at least 3 entries
    reg an, b;

    // Control-pin signals are written with AND/OR on top (not NOT), so that
    // each one maps to a single NAND/NOR gate.
    wire g     = ~RW & ~EMPTY;
    wire hold  = ~EN | (g & FULL);
    wire fen   = ~hold & ~Rst;
    // Only matters when an = 0; then EMPTY = 0 and g equals ~RW
    wire k     = ~g & ~FULL;
    wire e_sel = ~RW | ~an;
    // Low only for a push with at least 3 entries stored
    wire w     = ~b | ~g;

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

    // Last stage: loaded only by the push that fills the stack
    always @(posedge Clk) begin
        if (!hold) begin
            if (w) s3n <= 4'hF;
            else   s3n <= s2n;
        end
    end

    // Each 2:1 mux is split between the D input and the sync set/reset
    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : bits
            wire r0 = ~dataIn[i] & ~RW;
            wire d0 = ~s1n[i] | ~RW;
            wire r1 = ~s2n[i] | ~RW;
            wire d1 = ~s0[i] & ~RW;
            wire r2 = ~s1n[i] & ~RW;

            always @(posedge Clk) begin
                if (hold)    s0[i] <= s0[i];
                else if (r0) s0[i] <= 1'b0;
                else         s0[i] <= d0;
            end

            always @(posedge Clk) begin
                if (hold)    s1n[i] <= s1n[i];
                else if (r1) s1n[i] <= d1;
                else         s1n[i] <= 1'b1;
            end

            always @(posedge Clk) begin
                if (hold)    s2n[i] <= s2n[i];
                else if (r2) s2n[i] <= 1'b0;
                else         s2n[i] <= s3n[i];
            end
        end
    endgenerate
endmodule
