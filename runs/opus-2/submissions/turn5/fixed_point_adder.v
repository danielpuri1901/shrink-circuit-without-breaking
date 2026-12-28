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

	// x = a ^ sub
	// Chain k compares magnitudes, chain t does the addition; both share
	// the same generate/propagate terms.
	// Same signs:       result = x + b
	// neg  (b larger):  result = x + b + 1
	// f    (a larger):  result = ~(x + b)
	// The compare carry-in is the sign of a, so equal magnitudes with
	// opposite signs always select the positive sign (+0).
	// The compare result is unused when the signs are equal.
	wire as  = a[N-1];
	wire bs  = b[N-1];
	wire sub = (as | bs) & ~(as & bs);

	wire [N-1:1] k;      // compare chain
	wire [N-1:1] t;      // sum chain

	wire neg = sub & k[N-1];
	wire f   = sub & ~k[N-1];

	// Bit 0: one NAND-style XOR supplies the sum bit, the compare terms
	// and both generate terms, so a[0] ^ sub is not needed.
	wire m0 = ~(a[0] & b[0]);
	wire u0 = ~(a[0] & m0);
	wire v0 = ~(b[0] & m0);
	wire ga = ~(m0 | sub);     // generate when adding
	wire gs = ~(v0 | ~sub);    // generate when subtracting
	wire g0 = ~(ga | gs);
	assign c[0] = ~(u0 & v0);
	assign k[1] = ~(v0 & ~(u0 & as));
	assign t[1] = ~(g0 & ~(u0 & neg));

	genvar i;
	generate
		for (i = 1; i < N-1; i = i + 1) begin : g_bit
			wire x, g, p, h, s;
			assign x = ~(~(a[i] & ~sub) & ~(~a[i] & sub));
			assign g = ~(x & b[i]);
			assign p = (x | b[i]) & g;
			assign k[i+1] = ~(g & ~(p & k[i]));
			assign h = ~(p & t[i]);
			assign t[i+1] = ~(g & h);
			assign s = (p | t[i]) & h;
			assign c[i] = ~(~(s & ~f) & ~(~s & f));
		end
	endgenerate

	// Sign of the larger operand
	assign c[N-1] = ~(~(bs & k[N-1]) & ~(as & ~k[N-1]));

endmodule
