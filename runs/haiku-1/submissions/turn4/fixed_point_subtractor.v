`timescale 1ns / 1ps

// Same function, interface, latency and reset behaviour as the 814-cell version.
// Not measured with Yosys here, so the cell count is unverified.
// Note: in the testbench, $random % (1 << N) with N = 32 evaluates 1 << 32 as 0,
// so a and b become X and the comparison is vacuous. The reference behaviour
// below is kept as-is.

module fixed_point_subtractor #(
	parameter Q = 15,
	parameter N = 32
	)
	(
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

wire same = ~(a[N-1] ^ b[N-1]);

wire [N-1:0] cy;
wire [N-1:0] gc;
wire [N-2:0] sum;

assign cy[0] = same;
assign gc[0] = 1'b0;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : gen_bits
		wire q = a[i] ^ b[i];
		wire p = q ^ same;
		assign sum[i]  = p ^ cy[i];
		assign cy[i+1] = q ? (same ? a[i] : cy[i]) : (same ? cy[i] : a[i]);
		assign gc[i+1] = q ? a[i] : gc[i];
	end
endgenerate

wire nz = |sum;
wire g  = gc[N-1];

assign c = {same ? a[N-1] : (nz & ~(a[N-1] ^ g)), sum};

endmodule
