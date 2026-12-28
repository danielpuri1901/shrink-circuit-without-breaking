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

// Magnitude compare: kc[N-1] = (a[N-2:0] > b[N-2:0])
wire [N-1:0] kc;
assign kc[0] = 1'b0;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : cmp
		assign kc[i+1] = (a[i] & ~b[i]) | ((a[i] | ~b[i]) & kc[i]);
	end
endgenerate

wire agt = kc[N-1];
wire sa  = a[N-1];
wire sb  = b[N-1];

// add : a + b            (a positive, b negative, |a| > |b|)
// sub : x + ~y + 1       (a - b, or b - a when swapped)
wire add  = ~sa & sb & agt;
wire sub  = ~add;
wire swap = (sa ^ sb) & ~agt;

wire [N:0] cy;
assign cy[0] = sub;

// Per bit: x = swap ? b : a, y = (swap ? a : b) ^ sub
// Sum bit is x ^ y ^ cy = (a ^ b ^ sub) ^ cy, so the swap mux is only
// needed for the carry select, and the y operand is never formed.
generate
	for (i = 0; i < N; i = i + 1) begin : add_bit
		wire x = swap ? b[i] : a[i];
		wire p = a[i] ^ b[i] ^ sub;
		assign c[i] = p ^ cy[i];
		assign cy[i+1] = p ? cy[i] : x;
	end
endgenerate

endmodule
