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

    // q = SP - 1 (mod 8): 3 = empty, 7 = full
    reg [2:0] q;
    reg [3:0] m0, m1, m2, m3;

    wire a     = q[1] & q[0];
    wire full  = a & q[2];
    wire empty = a & ~q[2];

    wire r  = EN & Rst;
    wire wr = EN & ~RW & ~full;
    wire go = EN & (RW ? ~empty : ~full);

    wire w0 = wr & ~q[1] & ~q[0];
    wire w1 = wr & ~q[1] &  q[0];
    wire w2 = wr &  q[1] & ~q[0];
    wire w3 = wr &  q[1] &  q[0];

    always @* begin
        FULL  = full;
        EMPTY = empty;
        case (q[1:0])
            2'd0: dataOut = m0;
            2'd1: dataOut = m1;
            2'd2: dataOut = m2;
            default: dataOut = m3;
        endcase
    end

    always @(posedge Clk) begin
        if (r) begin
            q  <= 3'd3;
            m0 <= 4'h0;
            m1 <= 4'h0;
            m2 <= 4'h0;
            m3 <= 4'h0;
        end else begin
            if (go) q <= q + {~RW, ~RW, 1'b1};
            if (w0) m0 <= dataIn;
            if (w1) m1 <= dataIn;
            if (w2) m2 <= dataIn;
            if (w3) m3 <= dataIn;
        end
    end

endmodule
