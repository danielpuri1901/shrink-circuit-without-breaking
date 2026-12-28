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

wire [N-1:0] q;   // carry of a+b
wire [N-1:0] l;   // borrow of a-b; when adding, ends as (a <= b)
wire [N-2:0] s;

assign q[0] = 1'b0;
assign l[0] = add;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : g
		wire n1 = ~(a[i] & b[i]);
		wire n2 = ~(a[i] & ~b[i]);
		wire n3 = ~(~a[i] & b[i]);
		wire p  = ~(n2 & n3);

		// two independent short ripple chains
		wire v  = ~(p & q[i]);
		assign q[i+1] = ~(n1 & v);
		wire u  = ~(n2 & l[i]);
		assign l[i+1] = ~(n3 & u);

		if (i == 0) begin : first
			assign s[i] = p;
		end else begin : rest
			wire x = ~(sub & l[i]);
			wire y = ~(add & q[i]);
			wire k = ~(x & y);
			assign s[i] = p ^ k;
		end
	end
endgenerate

assign c[N-2:0] = s;
assign c[N-1] = add ? ((l[N-1] ^ a[N-1]) & (|s)) : a[N-1];

endmodule
