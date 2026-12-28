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

// Shared per-bit difference a ^ b, used by both the compare and the adder.
wire [N-1:0] dd = a ^ b;

// Magnitude compare: kc[N-1] = (a[N-2:0] > b[N-2:0]).
// Where a and b differ, the result is a; where they agree, it is the lower-bit result.
wire [N-1:0] kc;
assign kc[0] = 1'b0;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : cmp
		assign kc[i+1] = dd[i] ? a[i] : kc[i];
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

// Sum bit is a ^ b ^ sub ^ cy. When p = 0, the carry out is a ^ swap.
generate
	for (i = 0; i < N; i = i + 1) begin : add_bit
		wire p = dd[i] ^ sub;
		assign c[i] = p ^ cy[i];
		assign cy[i+1] = p ? cy[i] : (a[i] ^ swap);
	end
endgenerate

endmodule
