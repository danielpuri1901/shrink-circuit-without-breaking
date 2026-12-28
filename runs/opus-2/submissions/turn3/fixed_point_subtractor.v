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

// Magnitudes are added when the signs differ, subtracted when they match.
wire add = a[N-1] ^ b[N-1];
wire sub = ~add;

wire [N-1:0] k;   // carry of a + (b ^ sub) + sub
wire [N-1:0] l;   // a <= b, only meaningful when adding
wire [N-2:0] s;

assign k[0] = sub;
assign l[0] = 1'b1;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : g
		// conditionally inverted operand
		wire y  = b[i] ^ sub;

		wire n1 = ~(a[i] & y);
		wire n2 = ~(a[i] & n1);
		wire n3 = ~(y & n1);
		wire p  = ~(n2 & n3);

		// single add/subtract carry chain
		wire t  = ~(p & k[i]);
		assign k[i+1] = ~(n1 & t);

		// magnitude compare, sharing the half adder terms
		wire u  = ~(n2 & l[i]);
		assign l[i+1] = ~(n3 & u);

		if (i == 0) begin : first
			assign s[i] = a[i] ^ b[i];
		end else begin : rest
			wire m2 = ~(p & t);
			wire m3 = ~(k[i] & t);
			assign s[i] = ~(m2 & m3);
		end
	end
endgenerate

assign c[N-2:0] = s;
assign c[N-1] = add ? ((l[N-1] ^ a[N-1]) & (|s)) : a[N-1];

endmodule
