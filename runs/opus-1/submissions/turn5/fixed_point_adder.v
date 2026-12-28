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

wire [M:0]   k;         // carry chain of (a ^ s) + b
wire [M:0]   m;         // invert flag per bit
wire [M-1:0] p;         // propagate
wire [M-1:0] r;         // result magnitude

assign k[0] = 1'b0;
assign m[0] = s;

wire ng = ~(s & ~k[M]);    // low when subtracting with |a| >= |b|
wire lt = s & k[M];        // subtracting with |b| > |a|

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
		assign p[i] = p0 & ~p1;
		if (i == 0) begin : f
			assign k[1] = ~p0;
			assign m[1] = ~(ng & ~(s & p[0]));
			assign r[0] = a[0] ^ b[0];
		end
		else begin : f
			// d = p ^ carry
			wire d0 = ~(p[i] & k[i]);
			wire d1 = ~(p[i] | k[i]);
			wire d  = d0 & ~d1;
			assign k[i+1] = ~(p0 & d0);
			// r = d ^ m: full inversion when ng is low, else increment by m[0]
			wire r0 = ~(d & m[i]);
			wire r1 = ~(d | m[i]);
			assign r[i] = r0 & ~r1;
			// the AND term of the xor also feeds the increment chain
			assign m[i+1] = ~(ng & r0);
		end
	end
endgenerate

// equal magnitudes with different signs give a positive zero
wire z = s & (&p);

assign c[M-1:0] = r;
assign c[N-1]   = ~(sa & (lt | z)) & (sa | lt);

endmodule
