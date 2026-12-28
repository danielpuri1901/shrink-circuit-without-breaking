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

reg     [size-1:0]  a_r;
reg     [size-1:0]  b_r;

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

// 4x4 array multiplier (carry-save reduction)
wire p0 = a_r[0] & b_r[0];

// column 1
wire x1 = a_r[1] & b_r[0];
wire y1 = a_r[0] & b_r[1];
wire p1 = x1 ^ y1;
wire c1 = x1 & y1;

// column 2
wire q0 = a_r[2] & b_r[0];
wire q1 = a_r[1] & b_r[1];
wire q2 = a_r[0] & b_r[2];
wire s2a = q0 ^ q1 ^ q2;
wire c3a = (q0 & q1) | (q0 & q2) | (q1 & q2);
wire p2 = s2a ^ c1;
wire c3b = s2a & c1;

// column 3
wire r0 = a_r[3] & b_r[0];
wire r1 = a_r[2] & b_r[1];
wire r2 = a_r[1] & b_r[2];
wire r3 = a_r[0] & b_r[3];
wire s3a = r1 ^ r2 ^ r3;
wire c4a = (r1 & r2) | (r1 & r3) | (r2 & r3);
wire s3b = r0 ^ c3a ^ c3b;
wire c4b = (r0 & c3a) | (r0 & c3b) | (c3a & c3b);
wire p3 = s3a ^ s3b;
wire c4c = s3a & s3b;

// column 4
wire t1 = a_r[3] & b_r[1];
wire t2 = a_r[2] & b_r[2];
wire t3 = a_r[1] & b_r[3];
wire s4a = t1 ^ t2 ^ t3;
wire c5a = (t1 & t2) | (t1 & t3) | (t2 & t3);
wire s4b = c4a ^ c4b ^ c4c;
wire c5b = (c4a & c4b) | (c4a & c4c) | (c4b & c4c);
wire p4 = s4a ^ s4b;
wire c5c = s4a & s4b;

// column 5
wire u1 = a_r[3] & b_r[2];
wire u2 = a_r[2] & b_r[3];
wire s5a = u1 ^ u2 ^ c5a;
wire c6a = (u1 & u2) | (u1 & c5a) | (u2 & c5a);
wire p5 = s5a ^ c5b ^ c5c;
wire c6b = (s5a & c5b) | (s5a & c5c) | (c5b & c5c);

// column 6 and 7
wire v = a_r[3] & b_r[3];
wire p6 = v ^ c6a ^ c6b;
wire p7 = (v & c6a) | (v & c6b) | (c6a & c6b);

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        mul_out <= 'd0;
    end
    else begin
        mul_out <= {p7, p6, p5, p4, p3, p2, p1, p0};
    end
end

endmodule
