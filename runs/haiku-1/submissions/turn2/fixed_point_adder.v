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
wire [M-1:0] X = b[M-1:0] ^ {M{sub}};

// Ripple-carry adder: A + X, with X = B or ~B
wire [M:0] C;        // C[i] = carry into bit i, C[M] = carry out
wire [M-1:0] d;      // sum bits
// G[i] = sub & (&d[i-1:0]), used for the conditional increment and zero test
wire [M:0] G;

assign C[0] = 1'b0;
assign G[0] = sub;

genvar i;
generate
for (i = 0; i < M; i = i + 1) begin : bit_ch
	assign d[i] = A[i] ^ X[i] ^ C[i];
	assign C[i+1] = (A[i] & X[i]) | (C[i] & (A[i] ^ X[i]));
	assign G[i+1] = G[i] & d[i];
end
endgenerate

wire cout = C[M];

// Negate the difference when |A| < |B| in subtract mode
wire n = sub & ~cout;

// Low bits: d ^ v, where v[i] = n | G[i]
wire [M-1:0] low = d ^ ({M{n}} | G[M-1:0]);

// Sign: n ? (negative operand is the larger magnitude and difference is nonzero) : sa
wire top = n ? (~sa & ~G[M]) : sa;

assign c = {top, low};

endmodule
