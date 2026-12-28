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

	wire [N-1:0] lt;  // magnitude compare chain (|a| < |b|)
	wire [N-1:0] cy;  // carry (add) / borrow (subtract) chain

	// ties resolve so that a zero difference gets a positive sign
	assign lt[0] = a[N-1];
	assign cy[0] = 1'b0;

	// subtracting: 1 means the result is |b| - |a|
	wire sw = lt[N-1];

	genvar i;
	generate
		for (i = 0; i < N-1; i = i + 1) begin : g_bit
			wire qa, qb, p, y, u, k;
			assign qa = ~(a[i] & ~b[i]);
			assign qb = ~(~a[i] & b[i]);
			assign p  = ~(qa & qb);
			assign lt[i+1] = ~(qb & ~(lt[i] & qa));

			// y: carry/borrow propagates through this bit
			assign y = ~(~(p & ~d) & ~(~p & d));
			// u: smaller operand (when adding, a == b wherever it is used)
			assign u = ~(~(a[i] & sw) & ~(b[i] & ~sw));
			assign k = ~(~y & u);
			assign cy[i+1] = ~(k & ~(y & cy[i]));

			assign c[i] = ~(~(p & ~cy[i]) & ~(~p & cy[i]));
		end
	endgenerate

	assign c[N-1] = a[N-1] ^ (d & sw);

endmodule
