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
wire [N-2:0] bx = b[N-2:0] ^ {(N-1){same}};

wire [N-1:0] cy;     // adder carry chain
wire [N-1:0] gc;     // comparator carry chain: carry-out of ma + ~mb = (ma > mb)
wire [N-2:0] sum;

assign cy[0] = same;
assign gc[0] = 1'b0;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : gen_bits
		wire p = a[i] ^ bx[i];
		assign sum[i]   = p ^ cy[i];
		assign cy[i+1]  = (a[i] & bx[i]) | (cy[i] & p);
		assign gc[i+1]  = (a[i] & ~b[i]) | (gc[i] & (a[i] | ~b[i]));
	end
endgenerate

wire nz = |sum;
wire g  = gc[N-1];

assign c = {same ? a[N-1] : (~(a[N-1] ^ g) & nz), sum};

endmodule
