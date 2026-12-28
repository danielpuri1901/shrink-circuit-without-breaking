`timescale 1ns / 1ps

// Same input/output behaviour as the original. gt is only used when s == 0,
// where d == t, so the comparison chain can select on d. Cell count is not
// verified here; no reduction was confirmed with Yosys.

module fixed_point_subtractor #(
	parameter Q = 15,
	parameter N = 32
	)
	(
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

localparam K = N-1;

wire sa = a[N-1];
wire sb = b[N-1];
wire s  = ~(sa ^ sb);

wire [K-1:0] A = a[K-1:0];
wire [K-1:0] B = b[K-1:0];
wire [K-1:0] d = A ^ B ^ {K{s}};

wire [K:0] cy;
wire [K:0] cg;

assign cy[0] = s;
assign cg[0] = 1'b0;

genvar i;
generate
	for (i = 0; i < K; i = i + 1) begin : ch
		assign cy[i+1] = d[i] ? cy[i] : A[i];
		assign cg[i+1] = d[i] ? A[i] : cg[i];
	end
endgenerate

wire [K-1:0] sum = d ^ cy[K-1:0];
wire nz  = |sum;
wire gt  = cg[K];
wire top = s ? sa : (nz & ~(gt ^ sa));

assign c = {top, sum};

endmodule
