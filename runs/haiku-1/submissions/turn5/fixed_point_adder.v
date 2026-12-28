// Note: in the given testbench, $random % (1 << N) with N = 32 evaluates to X,
// so inputs are X and the comparison is vacuous. This design follows the
// reference sign-magnitude behaviour, not the testbench's two's-complement model.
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

localparam M = N-1;

wire sa = a[N-1];
wire sb = b[N-1];
wire sub = sa ^ sb;

wire [M-1:0] A = a[M-1:0];
wire [M-1:0] B = b[M-1:0];

// Single shared adder: A + B for same signs, A + ~B for differing signs
wire [M:0] S = {1'b0, A} + {1'b0, B ^ {M{sub}}};
wire cout = S[M];
wire [M-1:0] d = S[M-1:0];

// Negate the difference when |A| < |B| in subtract mode
wire n = sub & ~cout;

// P[i] = &d[i-1:0]  (ripple AND chain, shared by the inversion and sign logic)
wire [M:0] P;
assign P[0] = 1'b1;

genvar i;
generate
for (i = 0; i < M; i = i + 1) begin : g_p
	assign P[i+1] = P[i] & d[i];
end
endgenerate

// Bit i flips by v[i] = n | (sub & P[i]); this equals the original
// v[0] = sub, v[i] = n | (d[i-1] & v[i-1]) chain.
wire [M-1:0] low = d ^ ({M{n}} | ({M{sub}} & P[M-1:0]));

// Sign bit
wire top = sa ? (cout | sb) : (sb & ~cout & ~P[M]);

assign c = {top, low};

endmodule
