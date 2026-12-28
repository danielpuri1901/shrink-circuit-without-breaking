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

wire [M-1:0] ma = a[N-2:0];
wire [M-1:0] mb = b[N-2:0];
wire s  = a[N-1] ^ b[N-1];
wire lt = (ma < mb);
wire sw = s & lt;

wire [M-1:0] x = sw ? mb : ma;
wire [M-1:0] y = sw ? ma : mb;
wire [M-1:0] low = x + (y ^ {M{s}}) + {{(M-1){1'b0}}, s};

wire nz = |low;
wire sign = s ? (a[N-1] ? (~lt & nz) : lt) : a[N-1];

assign c = {sign, low};

endmodule
