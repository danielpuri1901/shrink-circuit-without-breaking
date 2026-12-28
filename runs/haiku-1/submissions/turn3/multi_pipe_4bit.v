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

// partial products and full/half-adder reduction for a 4x4 unsigned multiply
wire p0 = mul_a[0] & mul_b[0];

// column 1
wire pp01 = mul_a[1] & mul_b[0];
wire pp10 = mul_a[0] & mul_b[1];
wire p1   = pp01 ^ pp10;
wire c1   = pp01 & pp10;

// column 2
wire pp02 = mul_a[2] & mul_b[0];
wire pp11 = mul_a[1] & mul_b[1];
wire pp20 = mul_a[0] & mul_b[2];
wire t2   = pp02 ^ pp11;
wire x2   = t2 ^ pp20;
wire y2   = (pp02 & pp11) | (t2 & pp20);
wire p2   = x2 ^ c1;
wire z2   = x2 & c1;

// column 3
wire pp03 = mul_a[3] & mul_b[0];
wire pp12 = mul_a[2] & mul_b[1];
wire pp21 = mul_a[1] & mul_b[2];
wire pp30 = mul_a[0] & mul_b[3];
wire t3a  = pp03 ^ pp12;
wire u    = t3a ^ pp21;
wire v1   = (pp03 & pp12) | (t3a & pp21);
wire t3b  = u ^ pp30;
wire w    = t3b ^ y2;
wire v2   = (u & pp30) | (t3b & y2);
wire p3   = w ^ z2;
wire v3   = w & z2;

// column 4
wire pp13 = mul_a[3] & mul_b[1];
wire pp22 = mul_a[2] & mul_b[2];
wire pp31 = mul_a[1] & mul_b[3];
wire t4   = pp13 ^ pp22;
wire q    = t4 ^ pp31;
wire r    = (pp13 & pp22) | (t4 & pp31);
wire t5   = q ^ v1;
wire sq   = t5 ^ v2;
wire t    = (q & v1) | (t5 & v2);
wire p4   = sq ^ v3;
wire k    = sq & v3;

// column 5
wire pp23 = mul_a[3] & mul_b[2];
wire pp32 = mul_a[2] & mul_b[3];
wire t6   = pp23 ^ pp32;
wire g    = t6 ^ r;
wire h    = (pp23 & pp32) | (t6 & r);
wire t7   = g ^ t;
wire p5   = t7 ^ k;
wire m    = (g & t) | (t7 & k);

// column 6 and 7
wire pp33 = mul_a[3] & mul_b[3];
wire t8   = pp33 ^ h;
wire p6   = t8 ^ m;
wire p7   = (pp33 & h) | (t8 & m);

wire [N-1:0] product = {p7, p6, p5, p4, p3, p2, p1, p0};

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
