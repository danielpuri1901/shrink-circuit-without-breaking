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
wire an  = ~(a[N-1] & ~b[N-1]);   // low when only a is negative
wire bn  = ~(~a[N-1] & b[N-1]);   // low when only b is negative
wire sub = an & bn;

wire [N-1:1] k;   // carry of a + (b ^ sub) + sub
wire [N-1:1] l;   // a <= b, only meaningful when adding
wire [N-2:0] s;

// Bit 0: the carry in equals the operand inversion, so it collapses to
// k[1] = b[0] ? a[0] : sub
wire f2 = ~(a[0] & ~b[0]);
wire f3 = ~(~a[0] & b[0]);
assign s[0] = ~(f2 & f3);
assign k[1] = f3 & (b[0] | sub);
assign l[1] = f2;

genvar i;
generate
	for (i = 1; i < N-1; i = i + 1) begin : g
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

		wire m2 = ~(p & t);
		wire m3 = ~(k[i] & t);
		assign s[i] = ~(m2 & m3);
	end
endgenerate

assign c[N-2:0] = s;

// Sign: kept when both are negative, otherwise from the compare, never on zero
wire pick = (~an & ~l[N-1]) | (~bn & l[N-1]);
assign c[N-1] = (a[N-1] & b[N-1]) | (pick & (|s));

endmodule
