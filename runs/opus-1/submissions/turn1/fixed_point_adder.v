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
wire s  = sa ^ sb;      // signs differ: subtract magnitudes
wire ns = ~s;

wire [M:0]   k;         // shared carry / borrow chain
wire [M:0]   t;         // conditional negate chain
wire [M-1:0] d;         // raw sum / difference
wire [M-1:0] r;         // result magnitude

assign k[0] = 1'b0;
assign t[0] = 1'b0;

// difference went negative
wire nneg = ~(s & k[M]);

genvar i;
generate
	for (i = 0; i < M; i = i + 1) begin : g
		// q = b ^ carry
		wire n0 = ~(b[i] & k[i]);
		wire n1 = ~(b[i] & n0);
		wire n2 = ~(k[i] & n0);
		wire q  = ~(n1 & n2);
		// d = a ^ q
		wire e1 = ~(q & a[i]);
		wire e2 = ~(q & e1);
		wire e3 = ~(a[i] & e1);
		assign d[i] = ~(e2 & e3);
		// next carry (add) or borrow (subtract)
		wire y1 = ~(e1 | s);
		wire y2 = ~(e2 | ns);
		wire y  = ~(y1 | y2);
		assign k[i+1] = ~(n0 & y);
		// conditional two's complement negate
		wire o  = ~(d[i] | t[i]);
		wire w  = d[i] & t[i];
		assign r[i]   = ~(o | w);
		assign t[i+1] = ~(o | nneg);
	end
endgenerate

wire nz = |d;

assign c[M-1:0] = r;
assign c[N-1]   = (sa & nneg & (sb | nz)) | ~(sa | nneg);

endmodule
