`timescale 1ns/1ns
module multi_pipe_4bit#(
	parameter size = 4
)(
	input						clk		,
	input						rst_n	,
	input	[size-1:0]			mul_a	,
	input	[size-1:0]			mul_b	,

	output	reg	[size*2-1:0]	mul_out
);

reg [size-1:0] a_r;
reg [size-1:0] b_r;

always @(posedge clk or negedge rst_n) begin
	if(!rst_n) begin
		a_r <= 'd0;
		b_r <= 'd0;
	end
	else begin
		a_r <= mul_a;
		b_r <= mul_b;
	end
end

// Partial products: pp_i[j] = a[j] & b[i]
wire [3:0] pp0 = a_r & {4{b_r[0]}};
wire [3:0] pp1 = a_r & {4{b_r[1]}};
wire [3:0] pp2 = a_r & {4{b_r[2]}};
wire [3:0] pp3 = a_r & {4{b_r[3]}};

// Row 1: pp0 + (pp1 << 1)
wire h1s = pp0[1] ^ pp1[0];
wire h1c = pp0[1] & pp1[0];
wire f2a = pp0[2] ^ pp1[1];
wire s2  = f2a ^ h1c;
wire c2  = (pp0[2] & pp1[1]) | (f2a & h1c);
wire f3a = pp0[3] ^ pp1[2];
wire s3  = f3a ^ c2;
wire c3  = (pp0[3] & pp1[2]) | (f3a & c2);
wire s4  = pp1[3] ^ c3;
wire c4  = pp1[3] & c3;

// Row 2: + (pp2 << 2)
wire q2  = s2 ^ pp2[0];
wire d2  = s2 & pp2[0];
wire f3b = s3 ^ pp2[1];
wire q3  = f3b ^ d2;
wire e3  = (s3 & pp2[1]) | (f3b & d2);
wire f4b = s4 ^ pp2[2];
wire q4  = f4b ^ e3;
wire g4  = (s4 & pp2[2]) | (f4b & e3);
wire f5b = c4 ^ pp2[3];
wire q5  = f5b ^ g4;
wire h5  = (c4 & pp2[3]) | (f5b & g4);
wire q6  = h5;

// Row 3: + (pp3 << 3)
wire p3  = q3 ^ pp3[0];
wire i3  = q3 & pp3[0];
wire f4c = q4 ^ pp3[1];
wire p4  = f4c ^ i3;
wire j4  = (q4 & pp3[1]) | (f4c & i3);
wire f5c = q5 ^ pp3[2];
wire p5  = f5c ^ j4;
wire k5  = (q5 & pp3[2]) | (f5c & j4);
wire f6c = q6 ^ pp3[3];
wire p6  = f6c ^ k5;
wire p7  = (q6 & pp3[3]) | (f6c & k5);

wire [size*2-1:0] product = {p7, p6, p5, p4, p3, q2, h1s, pp0[0]};

always @(posedge clk or negedge rst_n) begin
	if(!rst_n) begin
		mul_out <= 'd0;
	end
	else begin
		mul_out <= product;
	end
end

endmodule
