// Ripple-carry sum in the first stage, followed by a pure delay line.
// The chain carries the inverted carry (d). The sum is derived from the
// carry out (mirror adder form), so no XOR of the operands is needed:
//   sum = all three inputs high, or carry out low with any input high.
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

wire [DATA_WIDTH:0] d;
wire [DATA_WIDTH:0] sum;

assign d[0] = 1'b1;
assign sum[DATA_WIDTH] = ~d[DATA_WIDTH];

genvar i;
generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : fa
        wire n1, nr, any, all;
        assign n1  = ~(adda[i] & addb[i]);
        assign nr  = ~(adda[i] | addb[i]);
        assign d[i+1] = ~(~nr & ~(d[i] & n1));
        assign any = ~(nr & d[i]);
        assign all = ~(n1 | d[i]);
        assign sum[i] = ~(~all & ~(d[i+1] & any));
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
