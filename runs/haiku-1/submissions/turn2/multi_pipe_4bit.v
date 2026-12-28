`timescale 1ns/1ns
module multi_pipe_4bit#(
	parameter size = 4
)(
	input 						clk 		,
	input 						rst_n		,
	input	[size-1:0]			mul_a		,
	input	[size-1:0]			mul_b		,

	output	reg	[size*2-1:0]	mul_out
);

parameter N = 2 * size;

reg     [N-1:0]     prod_r;

wire    [size-1:0]  a = mul_a;
wire    [size-1:0]  b = mul_b;

// partial products and carry-save adder tree for a 4x4 unsigned multiply
wire p00 = a[0] & b[0];

wire pp01 = a[1] & b[0];
wire pp10 = a[0] & b[1];
wire s1   = pp01 ^ pp10;
wire c1   = pp01 & pp10;

wire pp02 = a[2] & b[0];
wire pp11 = a[1] & b[1];
wire pp20 = a[0] & b[2];
wire x2   = pp02 ^ pp11 ^ pp20;
wire y2   = (pp02 & pp11) | (pp11 & pp20) | (pp02 & pp20);
wire o2   = x2 ^ c1;
wire z2   = x2 & c1;

wire pp03 = a[3] & b[0];
wire pp12 = a[2] & b[1];
wire pp21 = a[1] & b[2];
wire pp30 = a[0] & b[3];
wire u    = pp03 ^ pp12 ^ pp21;
wire v1   = (pp03 & pp12) | (pp12 & pp21) | (pp03 & pp21);
wire w    = u ^ pp30 ^ y2;
wire v2   = (u & pp30) | (pp30 & y2) | (u & y2);
wire o3   = w ^ z2;
wire v3   = w & z2;

wire pp13 = a[3] & b[1];
wire pp22 = a[2] & b[2];
wire pp31 = a[1] & b[3];
wire q    = pp13 ^ pp22 ^ pp31;
wire r    = (pp13 & pp22) | (pp22 & pp31) | (pp13 & pp31);
wire sq   = q ^ v1 ^ v2;
wire t    = (q & v1) | (v1 & v2) | (q & v2);
wire o4   = sq ^ v3;
wire k    = sq & v3;

wire pp23 = a[3] & b[2];
wire pp32 = a[2] & b[3];
wire g    = pp23 ^ pp32 ^ r;
wire h    = (pp23 & pp32) | (pp32 & r) | (pp23 & r);
wire o5   = g ^ t ^ k;
wire m    = (g & t) | (t & k) | (g & k);

wire pp33 = a[3] & b[3];
wire o6   = pp33 ^ h ^ m;
wire o7   = (pp33 & h) | (h & m) | (pp33 & m);

wire [N-1:0] product = {o7, o6, o5, o4, o3, o2, s1, p00};

// single pipeline register on the product, then output register
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        prod_r <= 'd0;
    end
    else begin
        prod_r <= product;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        mul_out <= 'd0;
    end
    else begin
        mul_out <= prod_r;
    end
end

endmodule
