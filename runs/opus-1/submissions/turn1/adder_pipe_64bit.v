// The full sum is formed in the first stage with a ripple-carry chain, and only
// the 65-bit result is delayed, so no operand skew registers are needed.
// Trade-off: the carry path is DATA_WIDTH bits long in one cycle.
module adder_pipe_64bit
#(
    parameter DATA_WIDTH = 64,
    parameter STG_WIDTH = 16
)
(
    input clk,
    input rst_n,
    input i_en,
    input [DATA_WIDTH-1:0] adda,
    input [DATA_WIDTH-1:0] addb,
    output [DATA_WIDTH:0] result,
    output reg o_en
);

reg stage1;
reg stage2;
reg stage3;

reg [DATA_WIDTH:0] r1;
reg [DATA_WIDTH:0] r2;
reg [DATA_WIDTH:0] r3;
reg [DATA_WIDTH:0] r4;

wire [DATA_WIDTH:0] c;
wire [DATA_WIDTH:0] sum;

assign c[0] = 1'b0;
assign sum[DATA_WIDTH] = c[DATA_WIDTH];

genvar i;
generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : fa
        wire n1, n2, n3, p, n4, n5, n6;
        assign n1 = ~(adda[i] & addb[i]);
        assign n2 = ~(adda[i] & n1);
        assign n3 = ~(addb[i] & n1);
        assign p  = ~(n2 & n3);
        assign n4 = ~(p & c[i]);
        assign n5 = ~(p & n4);
        assign n6 = ~(c[i] & n4);
        assign sum[i] = ~(n5 & n6);
        assign c[i+1] = ~(n1 & n4);
    end
endgenerate

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        stage1 <= 1'b0;
        stage2 <= 1'b0;
        stage3 <= 1'b0;
        o_en   <= 1'b0;
    end
    else begin
        stage1 <= i_en;
        stage2 <= stage1;
        stage3 <= stage2;
        o_en   <= stage3;
    end
end

always @(posedge clk, negedge rst_n) begin
    if (!rst_n)
        r1 <= 'd0;
    else if (i_en)
        r1 <= sum;
end

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        r2 <= 'd0;
        r3 <= 'd0;
        r4 <= 'd0;
    end
    else begin
        r2 <= r1;
        r3 <= r2;
        r4 <= r3;
    end
end

assign result = r4;

endmodule
