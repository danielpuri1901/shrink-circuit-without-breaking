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

	// Single ripple add/subtract of the magnitudes (a+b or a-b),
	// followed by a ripple conditional negate.
	wire as  = a[N-1];
	wire bs  = b[N-1];
	wire sub = as ^ bs;
	wire add = ~sub;

	wire [N-1:0] k;      // carry (add) or borrow (sub)
	wire [N-1:0] n;      // invert flags for the negate
	wire [N-2:0] t;      // raw sum or difference
	wire [N-2:0] y;      // result magnitude

	wire neg = sub & k[N-1];

	assign k[0] = 1'b0;
	assign n[0] = 1'b0;

	genvar i;
	generate
		for (i = 0; i < N-1; i = i + 1) begin : g_bit
			wire bk, r, w, z, lo, hi;
			// r = b ^ carry
			assign bk = ~(b[i] & k[i]);
			assign r  = ~(~(b[i] & bk) & ~(k[i] & bk));
			// t = r ^ a
			assign w  = ~(r & a[i]);
			assign z  = ~(r & w);
			assign t[i] = ~(z & ~(a[i] & w));
			// carry uses r&a when adding, r&~a when subtracting
			assign k[i+1] = ~(bk & ~(~(w | sub) | ~(z | add)));
			// conditional negate
			assign lo = ~(t[i] | n[i]);
			assign hi = ~(t[i] & n[i]);
			assign y[i] = ~(lo | ~hi);
			assign n[i+1] = ~(lo | ~neg);
		end
	endgenerate

	assign c[N-2:0] = y;
	assign c[N-1]   = as ? (bs | (~neg & (|t))) : neg;

endmodule
