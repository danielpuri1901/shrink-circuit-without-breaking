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

	wire [N-1:0] w;   // compare borrow chain
	wire [N-1:0] y;   // result borrow chain (end-around borrow)

	// On equal magnitudes the compare chain returns its start value.
	// Starting from the sign of a makes the sign of a zero difference 0,
	// and the magnitude is 0 for either borrow value.
	assign w[0] = a[N-1];

	wire neg = d & w[N-1];      // subtracting, difference is negative
	wire k   = ~(d & ~w[N-1]);  // invert the result

	assign y[0] = neg;

	genvar i;
	generate
		for (i = 0; i < N-1; i = i + 1) begin : g_bit
			wire u, p, g, x;
			// subtract: x = a - b - neg ; add: x = ~(a + b)
			assign u = a[i] ^ e;
			assign p = u ^ b[i];
			assign g = ~u & b[i];
			assign w[i+1] = g | (~p & w[i]);
			assign y[i+1] = g | (~p & y[i]);
			assign x = p ^ y[i];
			assign c[i] = x ^ k;
		end
	endgenerate

	assign c[N-1] = a[N-1] ^ neg;

endmodule
