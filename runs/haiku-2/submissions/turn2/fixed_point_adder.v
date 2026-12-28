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

wire [M-1:0] ma = a[M-1:0];
wire [M-1:0] mb = b[M-1:0];
wire sa = a[N-1];
wire s  = a[N-1] ^ b[N-1];
wire [M-1:0] bb = mb ^ {M{s}};

wire [M:0] cy;
wire [M-1:0] d;
wire [M-1:0] low;
wire [M:0] pr;

assign cy[0] = s;
assign pr[0] = 1'b0;

genvar i;
generate
	for (i = 0; i < M; i = i + 1) begin : g_add
		wire p = ma[i] ^ bb[i];
		assign d[i] = p ^ cy[i];
		assign cy[i+1] = (ma[i] & bb[i]) | (p & cy[i]);
	end
endgenerate

wire cout = cy[M];
wire neg  = s & ~cout;

generate
	for (i = 0; i < M; i = i + 1) begin : g_neg
		assign pr[i+1] = pr[i] | d[i];
		assign low[i] = d[i] ^ (neg & pr[i]);
	end
endgenerate

wire nz = pr[M];
wire sign = s ? (sa ? (cout & nz) : ~cout) : sa;

assign c = {sign, low};

endmodule
