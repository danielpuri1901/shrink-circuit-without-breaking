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

    wire full  = &q;
    wire empty = ~q[2] & q[1] & q[0];

    wire wr = EN & ~RW & ~full;
    wire w0 = wr & (q[1:0] == 2'd0);
    wire w1 = wr & (q[1:0] == 2'd1);
    wire w2 = wr & (q[1:0] == 2'd2);
    wire w3 = wr & (q[1:0] == 2'd3);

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

    always @ (posedge Clk) begin
        if (EN & Rst) begin
            q  <= 3'd3;
            m0 <= 4'h0;
            m1 <= 4'h0;
            m2 <= 4'h0;
            m3 <= 4'h0;
        end else begin
            if (EN & (RW ? ~empty : ~full))
                q <= q + (RW ? 3'd1 : 3'd7);
            if (w0) m0 <= dataIn;
            if (w1) m1 <= dataIn;
            if (w2) m2 <= dataIn;
            if (w3) m3 <= dataIn;
        end
    end

endmodule
