`timescale 1ns / 1ps

module fixed_point_adder #(
	//Parameterized values
	parameter Q = 15,
	parameter N = 32
	)
	(
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

	// signs differ: magnitudes are subtracted
	wire d = a[N-1] ^ b[N-1];

	wire [N-2:0] t;   // a magnitude, inverted when subtracting
	wire [N-2:0] s;   // t + b
	wire [N-2:0] m;   // result magnitude
	wire [N-1:0] cy;  // adder carries
	wire [N-1:0] j;   // conditional invert / increment chain

	// when subtracting, carry out means |b| > |a|
	wire neg = d & cy[N-1];
	wire nn  = d & ~cy[N-1];

	assign cy[0] = 1'b0;
	assign j[0]  = d;

	genvar i;
	generate
		for (i = 0; i < N-1; i = i + 1) begin : g_bit
			wire g1, p, g2, g3;
			assign t[i] = a[i] ^ d;
			assign g1 = ~(t[i] & b[i]);
			assign p  = (t[i] | b[i]) & g1;
			assign g2 = ~(p & cy[i]);
			assign s[i] = (p | cy[i]) & g2;
			assign cy[i+1] = ~(g1 & g2);
			// add: s ; |a|>=|b|: ~s ; |a|<|b|: s+1
			assign g3 = ~(s[i] & j[i]);
			assign m[i] = (s[i] | j[i]) & g3;
			assign j[i+1] = nn | ~g3;
		end
	endgenerate

	assign c[N-2:0] = m;
	assign c[N-1] = (a[N-1] ^ neg) & (~d | (|m));

endmodule
