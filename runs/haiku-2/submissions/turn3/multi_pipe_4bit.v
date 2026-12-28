`timescale 1ns/1ns
module multi_pipe_4bit#(
	parameter size = 4
)(
	input 						clk 		,
	input 						rst_n		,
	input	[size-1:0]			mul_a		,
	input	[size-1:0]			mul_b		,

	output	reg	[size*2-1:0]	mul_out
);

parameter N = 2 * size;

reg     [size-1:0]  a_r;
reg     [size-1:0]  b_r;

wire    [N-1:0]     a_ext = {{size{1'b0}}, a_r};
wire    [N-1:0]     mul_result[size-1:0];

genvar i;
generate
    for(i = 0; i < size; i = i + 1) begin:add
        assign mul_result[i] = b_r[i] ? (a_ext << i) : 'd0;
    end
endgenerate

wire    [N-1:0]     sum_lo = mul_result[0] + mul_result[1];
wire    [N-1:0]     sum_hi = mul_result[2] + mul_result[3];

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        a_r <= 'd0;
        b_r <= 'd0;
    end
    else begin
        a_r <= mul_a;
        b_r <= mul_b;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        mul_out <= 'd0;
    end
    else begin
        mul_out <= sum_lo + sum_hi;
    end
end

endmodule
