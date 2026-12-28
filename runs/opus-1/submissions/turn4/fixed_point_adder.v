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

localparam M = N - 1;

wire sa = a[N-1];
wire sb = b[N-1];

// signs differ: subtract magnitudes
wire sn0 = ~(sa & sb);
wire sn1 = ~(sa | sb);
wire s   = sn0 & ~sn1;

wire [M:0]   k;         // comparison carry chain of (a ^ s) + b
wire [M:0]   t;         // sum carry chain, carry-in from the comparison
wire [M-1:0] r;         // result magnitude

// With sa set the comparison is b >= a, otherwise b > a.
// A zero difference therefore always gets a positive sign.
assign k[0] = sa;

wire ln = ~(s & k[M]);
wire lt = ~ln;             // result is b - a
wire g  = s & ~k[M];       // result is a - b = ~(~a + b)

assign t[0] = lt;

genvar i;
generate
	for (i = 0; i < M; i = i + 1) begin : l
		// x = a ^ s
		wire x0 = ~(a[i] & s);
		wire x1 = ~(a[i] | s);
		wire x  = x0 & ~x1;
		// p = x ^ b
		wire p0 = ~(x & b[i]);
		wire p1 = ~(x | b[i]);
		wire p  = p0 & ~p1;
		// comparison carry
		wire k0 = ~(p & k[i]);
		assign k[i+1] = ~(p0 & k0);
		// sum carry
		wire d0 = ~(p & t[i]);
		assign t[i+1] = ~(p0 & d0);
		if (i == 0) begin : f
			assign r[0] = a[0] ^ b[0];
		end
		else begin : f
			// d = p ^ carry
			wire d1 = ~(p | t[i]);
			wire d  = d0 & ~d1;
			// conditional inversion
			wire r0 = ~(d & g);
			wire r1 = ~(d | g);
			assign r[i] = r0 & ~r1;
		end
	end
endgenerate

assign c[M-1:0] = r;
assign c[N-1]   = ~(sa & lt) & ~(~(sa | lt));

endmodule
