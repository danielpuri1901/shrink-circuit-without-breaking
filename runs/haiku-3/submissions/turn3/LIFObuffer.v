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

    // c = number of stored words (0 = empty, 4 = full); c[1:0] selects the slot
    reg [2:0] c;
    reg [3:0] m0, m1, m2, m3;

    wire full  = c[2];
    wire empty = ~(c[2] | c[1] | c[0]);

    wire push = EN & ~RW & ~full;
    wire pop  = EN & RW & ~empty;

    wire w0 = push & ~c[1] & ~c[0];
    wire w1 = push & ~c[1] &  c[0];
    wire w2 = push &  c[1] & ~c[0];
    wire w3 = push &  c[1] &  c[0];

    always @* begin
        FULL  = full;
        EMPTY = empty;
        case (c[1:0])
            2'd0: dataOut = m0;
            2'd1: dataOut = m1;
            2'd2: dataOut = m2;
            default: dataOut = m3;
        endcase
    end

    always @(posedge Clk) begin
        if (EN & Rst) begin
            c  <= 3'd0;
            m0 <= 4'h0;
            m1 <= 4'h0;
            m2 <= 4'h0;
            m3 <= 4'h0;
        end else begin
            if (push | pop) begin
                c[0] <= ~c[0];
                c[1] <= c[1] ^ ~(c[0] ^ push);
                c[2] <= push & c[1] & c[0];
            end
            if (w0) m0 <= dataIn;
            if (w1) m1 <= dataIn;
            if (w2) m2 <= dataIn;
            if (w3) m3 <= dataIn;
        end
    end

endmodule
