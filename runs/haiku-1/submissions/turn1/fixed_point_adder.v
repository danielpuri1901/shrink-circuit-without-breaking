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

// Conditional increment/inversion chain
reg [M-1:0] v;
integer i;
always @* begin
	v[0] = sub;
	for (i = 1; i < M; i = i + 1)
		v[i] = n | (d[i-1] & v[i-1]);
end

wire [M-1:0] low = d ^ v;

wire top = sa ? (cout | ~sub) : (sb & ~cout & ~(&d));

assign c = {top, low};

endmodule
