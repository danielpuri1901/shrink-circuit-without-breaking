`timescale 1ns / 1ps

module fixed_point_subtractor #(
	parameter Q = 15,
	parameter N = 32
	)
	(
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

wire same = ~(a[N-1] ^ b[N-1]);          // same sign: magnitude difference, otherwise sum

wire [N-1:0] cy;     // adder carry chain
wire [N-1:0] gc;     // comparator carry chain: (ma > mb)
wire [N-2:0] sum;

assign cy[0] = same;
assign gc[0] = 1'b0;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : gen_bits
		wire p = a[i] ^ b[i] ^ same;       // propagate of a + (b ^ same) + same
		assign sum[i]   = p ^ cy[i];
		assign cy[i+1]  = p ? cy[i] : a[i];
		// comparator only matters when signs differ, where p == a ^ b
		assign gc[i+1]  = p ? a[i] : gc[i];
	end
endgenerate

wire nz = |sum;
wire g  = gc[N-1];

assign c = {same ? a[N-1] : (~(a[N-1] ^ g) & nz), sum};

endmodule
