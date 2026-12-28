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

reg     [N-1:0]     prod_r;

wire [N-1:0] product = mul_a * mul_b;

// single pipeline register on the product, then output register
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        prod_r <= 'd0;
    end
    else begin
        prod_r <= product;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        mul_out <= 'd0;
    end
    else begin
        mul_out <= prod_r;
    end
end

endmodule
