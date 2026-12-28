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

reg [3:0] a_r;
reg [3:0] b_r;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        a_r <= 4'd0;
        b_r <= 4'd0;
    end
    else begin
        a_r <= mul_a;
        b_r <= mul_b;
    end
end

// partial products
wire x00 = a_r[0] & b_r[0];
wire x10 = a_r[1] & b_r[0];
wire x01 = a_r[0] & b_r[1];
wire x20 = a_r[2] & b_r[0];
wire x11 = a_r[1] & b_r[1];
wire x02 = a_r[0] & b_r[2];
wire x30 = a_r[3] & b_r[0];
wire x21 = a_r[2] & b_r[1];
wire x12 = a_r[1] & b_r[2];
wire x03 = a_r[0] & b_r[3];
wire x31 = a_r[3] & b_r[1];
wire x22 = a_r[2] & b_r[2];
wire x13 = a_r[1] & b_r[3];
wire x32 = a_r[3] & b_r[2];
wire x23 = a_r[2] & b_r[3];
wire x33 = a_r[3] & b_r[3];

// column 1
wire p1  = x10 ^ x01;
wire c1  = x10 & x01;

// column 2
wire s2a = x20 ^ x11 ^ x02;
wire c3a = (x20 & x11) | (x02 & (x20 ^ x11));
wire p2  = s2a ^ c1;
wire c3b = s2a & c1;

// column 3
wire s3a = x30 ^ x21 ^ x12;
wire c4a = (x30 & x21) | (x12 & (x30 ^ x21));
wire s3b = x03 ^ c3a ^ c3b;
wire c4b = (x03 & c3a) | (c3b & (x03 ^ c3a));
wire p3  = s3a ^ s3b;
wire c4c = s3a & s3b;

// column 4
wire s4a = x31 ^ x22 ^ x13;
wire c5a = (x31 & x22) | (x13 & (x31 ^ x22));
wire s4b = c4a ^ c4b ^ c4c;
wire c5b = (c4a & c4b) | (c4c & (c4a ^ c4b));
wire p4  = s4a ^ s4b;
wire c5c = s4a & s4b;

// column 5
wire s5a = x32 ^ x23 ^ c5a;
wire c6a = (x32 & x23) | (x32 & c5a) | (x23 & c5a);
wire p5  = s5a ^ c5b ^ c5c;
wire c6b = (s5a & c5b) | (c5c & (s5a ^ c5b));

// column 6
wire p6  = x33 ^ c6a ^ c6b;
wire p7  = (x33 & c6a) | (c6b & (x33 ^ c6a));

wire [N-1:0] prod = {p7, p6, p5, p4, p3, p2, p1, x00};

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        mul_out <= 'd0;
    end
    else begin
        mul_out <= prod;
    end
end

endmodule
