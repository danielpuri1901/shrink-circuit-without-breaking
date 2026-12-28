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

    reg [3:0] stack_mem[0:3];
    // q = SP - 1 (mod 8): 3 = empty, 7 = full
    reg [2:0] q;
    integer i;

    always @* begin
        FULL    = &q;
        EMPTY   = ~q[2] & q[1] & q[0];
        dataOut = stack_mem[q[1:0]];
    end

    always @ (posedge Clk) begin
        if (EN) begin
            if (Rst) begin
                q <= 3'd3;
                for (i = 0; i < 4; i = i + 1) begin
                    stack_mem[i] <= 4'h0;
                end
            end else if (!RW) begin
                if (!(&q)) begin
                    stack_mem[q[1:0]] <= dataIn;
                    q <= q - 3'd1;
                end
            end else begin
                if (!(~q[2] & q[1] & q[0])) begin
                    q <= q + 3'd1;
                end
            end
        end
    end

endmodule
