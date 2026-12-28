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

// G[i] = sub & (&d[i-1:0]); shared by the increment chain and the zero test
wire [M:0] G;
assign G[0] = sub;

genvar i;
generate
for (i = 0; i < M; i = i + 1) begin : g
	assign G[i+1] = G[i] & d[i];
end
endgenerate

// Conditional inversion / increment: bit i flips by (n | G[i])
wire [M-1:0] low = d ^ ({M{n}} | G[M-1:0]);

// Sign bit
wire top = n ? ~(sa | G[M]) : sa;

assign c = {top, low};

endmodule
