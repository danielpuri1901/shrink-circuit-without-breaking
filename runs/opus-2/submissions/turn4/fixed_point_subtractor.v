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

wire [N-1:0] h;   // carry of a + b
wire [N-1:0] l;   // adding: a <= b, subtracting: borrow of a - b
wire [N-2:0] s;

assign h[0] = 1'b0;
assign l[0] = add;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : g
		// half adder / half subtractor terms shared by both chains
		wire n1 = ~(a[i] & b[i]);
		wire n2 = ~(a[i] & ~b[i]);
		wire n3 = ~(~a[i] & b[i]);
		wire p  = ~(n2 & n3);

		// carry chain
		wire t = ~(p & h[i]);
		assign h[i+1] = ~(n1 & t);

		// borrow chain, doubles as the magnitude compare
		wire u = ~(n2 & l[i]);
		assign l[i+1] = ~(n3 & u);

		if (i == 0) begin : first
			assign s[i] = p;
		end else begin : rest
			wire k = add ? h[i] : l[i];
			assign s[i] = p ^ k;
		end
	end
endgenerate

assign c[N-2:0] = s;
assign c[N-1] = add ? ((l[N-1] ^ a[N-1]) & (|s)) : a[N-1];

endmodule
