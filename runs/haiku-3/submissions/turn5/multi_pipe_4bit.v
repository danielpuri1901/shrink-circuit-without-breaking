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

// full adder, NAND-only structure: returns {carry, sum}
// Self-dual: inverted inputs give inverted {carry, sum}.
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

// half adder with INVERTED inputs an, bn; returns true {carry, sum}
function [1:0] ha2i;
    input an;
    input bn;
    reg n1, n2, n3;
    reg [1:0] r;
    begin
        n1 = ~(an & bn);
        n2 = ~(an & n1);
        n3 = ~(bn & n1);
        r[0] = ~(n2 & n3);      // a ^ b
        r[1] = ~(an | bn);      // a & b
        ha2i = r;
    end
endfunction

// half adder with TRUE inputs; returns {inverted carry, true sum}
function [1:0] ha2n;
    input a;
    input b;
    reg n1, n2, n3;
    reg [1:0] r;
    begin
        n1 = ~(a & b);
        n2 = ~(a & n1);
        n3 = ~(b & n1);
        r[0] = ~(n2 & n3);      // a ^ b
        r[1] = n1;              // ~(a & b)
        ha2n = r;
    end
endfunction

// partial products (inverted, one NAND each except x00)
wire x00 = a_r[0] & b_r[0];
wire n10 = ~(a_r[1] & b_r[0]);
wire n01 = ~(a_r[0] & b_r[1]);
wire n20 = ~(a_r[2] & b_r[0]);
wire n11 = ~(a_r[1] & b_r[1]);
wire n02 = ~(a_r[0] & b_r[2]);
wire n30 = ~(a_r[3] & b_r[0]);
wire n21 = ~(a_r[2] & b_r[1]);
wire n12 = ~(a_r[1] & b_r[2]);
wire n03 = ~(a_r[0] & b_r[3]);
wire n31 = ~(a_r[3] & b_r[1]);
wire n22 = ~(a_r[2] & b_r[2]);
wire n13 = ~(a_r[1] & b_r[3]);
wire n32 = ~(a_r[3] & b_r[2]);
wire n23 = ~(a_r[2] & b_r[3]);
wire n33 = ~(a_r[3] & b_r[3]);

// column 1
wire [1:0] h1  = ha2i(n10, n01);
wire       p1  = h1[0];
wire       c1  = h1[1];

// column 2
wire [1:0] f2  = fa3(n20, n11, n02);
wire       s2  = ~f2[0];
wire       nc3a = f2[1];
wire [1:0] h2  = ha2n(s2, c1);
wire       p2  = h2[0];
wire       nc3b = h2[1];

// column 3
wire [1:0] f3a = fa3(n30, n21, n12);
wire       ns3a = f3a[0];
wire       nc4a = f3a[1];
wire [1:0] f3b = fa3(n03, nc3a, nc3b);
wire       ns3b = f3b[0];
wire       nc4b = f3b[1];
wire [1:0] h3  = ha2n(~ns3a, ~ns3b);
wire       p3  = h3[0];
wire       nc4c = h3[1];

// column 4
wire [1:0] f4a = fa3(n31, n22, n13);
wire       ns4a = f4a[0];
wire       nc5a = f4a[1];
wire [1:0] f4b = fa3(nc4a, nc4b, nc4c);
wire       ns4b = f4b[0];
wire       nc5b = f4b[1];
wire [1:0] h4  = ha2n(~ns4a, ~ns4b);
wire       p4  = h4[0];
wire       nc5c = h4[1];

// column 5
wire [1:0] f5a = fa3(n32, n23, nc5a);
wire       ns5a = f5a[0];
wire       nc6a = f5a[1];
wire [1:0] f5b = fa3(ns5a, nc5b, nc5c);
wire       np5 = f5b[0];
wire       nc6b = f5b[1];
wire       p5  = ~np5;

// column 6
wire [1:0] f6 = fa3(n33, nc6a, nc6b);
wire       p6 = ~f6[0];
wire       p7 = ~f6[1];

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
