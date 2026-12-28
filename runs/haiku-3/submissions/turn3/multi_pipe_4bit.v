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

// operands stored inverted so partial products map to single NOR gates
reg [3:0] a_n;
reg [3:0] b_n;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        a_n <= 4'hF;
        b_n <= 4'hF;
    end
    else begin
        a_n <= ~mul_a;
        b_n <= ~mul_b;
    end
end

// full adder, NAND-only structure: returns {carry, sum}
function [1:0] fa3;
    input a;
    input b;
    input c;
    reg n1, n2, n3, x, n5, n6, n7;
    reg [1:0] r;
    begin
        n1 = ~(a & b);
        n2 = ~(a & n1);
        n3 = ~(b & n1);
        x  = ~(n2 & n3);
        n5 = ~(x & c);
        n6 = ~(x & n5);
        n7 = ~(c & n5);
        r[0] = ~(n6 & n7);
        r[1] = ~(n5 & n1);
        fa3 = r;
    end
endfunction

// half adder, NAND-only structure: returns {carry, sum}
function [1:0] ha2;
    input a;
    input b;
    reg n1, n2, n3;
    reg [1:0] r;
    begin
        n1 = ~(a & b);
        n2 = ~(a & n1);
        n3 = ~(b & n1);
        r[0] = ~(n2 & n3);
        r[1] = ~n1;
        ha2 = r;
    end
endfunction

// partial products (a_r[i] & b_r[j] == ~(a_n[i] | b_n[j]))
wire x00 = ~(a_n[0] | b_n[0]);
wire x10 = ~(a_n[1] | b_n[0]);
wire x01 = ~(a_n[0] | b_n[1]);
wire x20 = ~(a_n[2] | b_n[0]);
wire x11 = ~(a_n[1] | b_n[1]);
wire x02 = ~(a_n[0] | b_n[2]);
wire x30 = ~(a_n[3] | b_n[0]);
wire x21 = ~(a_n[2] | b_n[1]);
wire x12 = ~(a_n[1] | b_n[2]);
wire x03 = ~(a_n[0] | b_n[3]);
wire x31 = ~(a_n[3] | b_n[1]);
wire x22 = ~(a_n[2] | b_n[2]);
wire x13 = ~(a_n[1] | b_n[3]);
wire x32 = ~(a_n[3] | b_n[2]);
wire x23 = ~(a_n[2] | b_n[3]);
wire x33 = ~(a_n[3] | b_n[3]);

// column 1
wire [1:0] h1  = ha2(x10, x01);
wire       p1  = h1[0];
wire       c1  = h1[1];

// column 2
wire [1:0] f2  = fa3(x20, x11, x02);
wire       s2a = f2[0];
wire       c3a = f2[1];
wire [1:0] h2  = ha2(s2a, c1);
wire       p2  = h2[0];
wire       c3b = h2[1];

// column 3
wire [1:0] f3a = fa3(x30, x21, x12);
wire       s3a = f3a[0];
wire       c4a = f3a[1];
wire [1:0] f3b = fa3(x03, c3a, c3b);
wire       s3b = f3b[0];
wire       c4b = f3b[1];
wire [1:0] h3  = ha2(s3a, s3b);
wire       p3  = h3[0];
wire       c4c = h3[1];

// column 4
wire [1:0] f4a = fa3(x31, x22, x13);
wire       s4a = f4a[0];
wire       c5a = f4a[1];
wire [1:0] f4b = fa3(c4a, c4b, c4c);
wire       s4b = f4b[0];
wire       c5b = f4b[1];
wire [1:0] h4  = ha2(s4a, s4b);
wire       p4  = h4[0];
wire       c5c = h4[1];

// column 5
wire [1:0] f5a = fa3(x32, x23, c5a);
wire       s5a = f5a[0];
wire       c6a = f5a[1];
wire [1:0] f5b = fa3(s5a, c5b, c5c);
wire       p5  = f5b[0];
wire       c6b = f5b[1];

// column 6
wire [1:0] f6 = fa3(x33, c6a, c6b);
wire       p6 = f6[0];
wire       p7 = f6[1];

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
