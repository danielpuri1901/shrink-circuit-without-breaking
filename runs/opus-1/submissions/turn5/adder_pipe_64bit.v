// Ripple-carry sum in the first stage, followed by a pure delay line.
// Each bit is two shared XORs: the NAND inside each XOR is reused
// to form the carry, so the carry costs one extra gate per bit.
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
        wire n1, nr1, x, n2, nr2;
        assign n1  = ~(adda[i] & addb[i]);
        assign nr1 = ~(adda[i] | addb[i]);
        assign x   = ~(~n1 | nr1);
        assign n2  = ~(x & c[i]);
        assign nr2 = ~(x | c[i]);
        assign sum[i] = ~(~n2 | nr2);
        assign c[i+1] = ~(n1 & n2);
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
