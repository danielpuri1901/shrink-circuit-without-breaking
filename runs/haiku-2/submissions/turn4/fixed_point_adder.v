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
wire [M-1:0] p = ma ^ mb ^ {M{s}};

wire [M:0] ca;
wire [M:0] qc;
wire [M-1:0] low;
wire sel = s & ca[M];

assign ca[0] = 1'b1;
assign qc[0] = s;

genvar i;
generate
	for (i = 0; i < M; i = i + 1) begin : g_add
		assign ca[i+1] = p[i] ? ca[i] : ma[i];
		assign qc[i+1] = p[i] ? qc[i] : mb[i];
		assign low[i] = p[i] ^ (sel ? ca[i] : qc[i]);
	end
endgenerate

wire sign = s ? (sa ? ~qc[M] : ~ca[M]) : sa;

assign c = {sign, low};

endmodule
