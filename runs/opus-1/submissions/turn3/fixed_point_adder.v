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
wire [M:0]   u;         // subtracting, and all lower sum bits are ones
wire [M-1:0] r;         // result magnitude

wire nneg = ~(s & k[M]);   // low when |b| > |a| in a subtraction
wire g    = s & ~k[M];     // subtraction with |a| >= |b|: invert the sum

assign k[0] = 1'b0;
// When g is high and a is positive, u has no effect on any output,
// so the chain may be started from the resolved comparison.
assign u[0] = s & ~(g & ~sa);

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
		if (i == 0) begin : f
			assign k[1] = ~p0;
			assign u[1] = u[0] & p;
			assign r[0] = a[0] ^ b[0];
		end
		else begin : f
			// d = p ^ carry
			wire d0 = ~(p & k[i]);
			wire d1 = ~(p | k[i]);
			wire d  = d0 & ~d1;
			assign k[i+1] = ~(p0 & d0);
			// the prefix AND of p equals the prefix AND of d
			if (i % 2 == 0) begin : e
				assign u[i+1] = u[i] & p;
			end
			else begin : e
				assign u[i+1] = u[i] & d;
			end
			// conditional inversion / increment
			wire m  = u[i] | g;
			wire r0 = ~(d & m);
			wire r1 = ~(d | m);
			assign r[i] = r0 & ~r1;
		end
	end
endgenerate

assign c[M-1:0] = r;
assign c[N-1]   = (sa & nneg & ~u[M]) | ~(sa | nneg);

endmodule
