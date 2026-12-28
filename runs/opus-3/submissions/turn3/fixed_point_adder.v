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

	// signs differ: magnitudes are subtracted
	wire d = a[N-1] ^ b[N-1];
	wire e = ~d;

	wire [N-1:0] bw;  // borrow chain of u - b
	wire [N-1:0] z;   // subtracting and all lower bits are equal

	assign bw[0] = 1'b0;
	assign z[0]  = d;

	// subtracting without a final borrow: |a| >= |b|
	wire nn  = d & ~bw[N-1];
	wire neg = d & bw[N-1];

	genvar i;
	generate
		for (i = 0; i < N-1; i = i + 1) begin : g_bit
			wire u, p, x, k;
			// subtract: x = a - b ; add: x = ~a - b = ~(a + b)
			assign u = a[i] ^ e;
			assign p = u ^ b[i];
			assign x = p ^ bw[i];
			assign bw[i+1] = (~u & b[i]) | (~p & bw[i]);
			assign z[i+1]  = z[i] & ~p;
			// add: ~x ; |a|>=|b|: x ; |a|<|b|: -x
			assign k = ~(nn | z[i]);
			assign c[i] = x ^ k;
		end
	endgenerate

	// a zero difference gets a positive sign
	assign c[N-1] = (a[N-1] ^ neg) & ~z[N-1];

endmodule
