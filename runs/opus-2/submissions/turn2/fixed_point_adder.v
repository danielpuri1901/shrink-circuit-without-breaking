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

	// s = (a ^ sub) + b in one ripple chain.
	// Same signs:         result = s
	// |a| >= |b| (sub):   result = ~s
	// |a| <  |b| (sub):   result = s + 1
	wire as  = a[N-1];
	wire bs  = b[N-1];
	wire sub = as ^ bs;
	wire add = ~sub;

	wire [N-1:0] k;      // carry chain
	wire [N-1:0] e;      // sub & all lower bits equal (inverted at odd index)

	wire neg = sub & k[N-1];
	wire f   = ~(add | k[N-1]);
	wire fn  = ~f;

	// bit 0
	wire ab0, bb0;
	assign ab0  = ~(a[0] & b[0]);
	assign bb0  = ~(b[0] & ab0);
	assign c[0] = ~(~(a[0] & ab0) & bb0);
	assign k[0] = 1'b0;
	assign e[0] = sub;
	assign k[1] = ~(~(~(ab0 | sub) | ~(bb0 | add)));
	assign e[1] = ~(sub & ~c[0]);

	genvar i;
	generate
		for (i = 1; i < N-1; i = i + 1) begin : g_bit
			wire v, x, g, p, h, s, m, q;
			// x = a ^ sub
			assign v = ~(a[i] & sub);
			assign x = ~(~(a[i] & v) & ~(sub & v));
			if (i % 2 == 1) begin : g_odd
				// NOR full adder, p = ~(x ^ b)
				assign g = ~(x | b[i]);
				assign p = ~(~(x | g) | ~(b[i] | g));
				assign h = ~(p | k[i]);
				assign s = ~(~(p | h) | ~(k[i] | h));
				assign k[i+1] = ~(g | h);
				assign e[i+1] = ~(e[i] | p);
				// m = invert flag
				assign m = ~(fn & e[i]);
				assign q = ~(s & m);
				assign c[i] = ~(~(s & q) & ~(m & q));
			end
			else begin : g_even
				// NAND full adder, p = x ^ b
				assign g = ~(x & b[i]);
				assign p = ~(~(x & g) & ~(b[i] & g));
				assign h = ~(p & k[i]);
				assign s = ~(~(p & h) & ~(k[i] & h));
				assign k[i+1] = ~(g & h);
				assign e[i+1] = ~(e[i] & p);
				// m = inverted invert flag
				assign m = ~(f | e[i]);
				assign q = ~(s | m);
				assign c[i] = ~(~(s | q) | ~(m | q));
			end
		end
	endgenerate

	// Sign: zero difference always gives +0
	wire ne;
	generate
		if ((N-1) % 2 == 1) begin : g_ne_odd
			assign ne = e[N-1];
		end
		else begin : g_ne_even
			assign ne = ~e[N-1];
		end
	endgenerate

	assign c[N-1] = (as ^ neg) & ne;

endmodule
