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
wire [M-1:0] bx = b[M-1:0] ^ {M{sub}};   // B, or ~B when subtracting

// Explicit ripple-carry adder: d = A + bx, cout = carry out
wire [M-1:0] p = A ^ bx;
wire [M:0]   cy;
wire [M-1:0] d;
assign cy[0] = 1'b0;

genvar i;
generate
for (i = 0; i < M; i = i + 1) begin
	assign d[i]    = p[i] ^ cy[i];
	assign cy[i+1] = p[i] ? cy[i] : A[i];
end
endgenerate

wire cout = cy[M];

// Negate the difference when |A| < |B| in subtract mode
wire n = sub & ~cout;

// t[i] = sub & (&d[i-1:0]); shared by the conditional inversion and the zero test
wire [M:0] t;
assign t[0] = sub;

genvar j;
generate
for (j = 0; j < M; j = j + 1) begin
	assign t[j+1] = t[j] & d[j];
end
endgenerate

// Conditional inversion / increment: bit i flips by (n | t[i])
wire [M-1:0] low = d ^ ({M{n}} | t[M-1:0]);

// Sign bit
wire top = sa ? (cout | sb) : (sb & ~cout & ~t[M]);

assign c = {top, low};

endmodule
