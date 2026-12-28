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
// Self-dual: with all inputs inverted, outputs are inverted.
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
        r[0] = ~(n2 & n3);      // an ^ bn = a ^ b
        r[1] = ~(an | bn);      // a & b
        ha2i = r;
    end
endfunction

// inverted partial products (single NAND each)
wire x00n = ~(a_r[0] & b_r[0]);
wire x10n = ~(a_r[1] & b_r[0]);
wire x01n = ~(a_r[0] & b_r[1]);
wire x20n = ~(a_r[2] & b_r[0]);
wire x11n = ~(a_r[1] & b_r[1]);
wire x02n = ~(a_r[0] & b_r[2]);
wire x30n = ~(a_r[3] & b_r[0]);
wire x21n = ~(a_r[2] & b_r[1]);
wire x12n = ~(a_r[1] & b_r[2]);
wire x03n = ~(a_r[0] & b_r[3]);
wire x31n = ~(a_r[3] & b_r[1]);
wire x22n = ~(a_r[2] & b_r[2]);
wire x13n = ~(a_r[1] & b_r[3]);
wire x32n = ~(a_r[3] & b_r[2]);
wire x23n = ~(a_r[2] & b_r[3]);
wire x33n = ~(a_r[3] & b_r[3]);

// column 1
wire [1:0] h1  = ha2i(x10n, x01n);
wire       p1  = h1[0];
wire       c1  = h1[1];

// column 2
wire [1:0] f2  = fa3(x20n, x11n, x02n);
wire       s2a = f2[0];        // inverted
wire       c3a = f2[1];        // inverted
wire       c1n = ~c1;
wire [1:0] h2  = ha2i(s2a, c1n);
wire       p2  = h2[0];
wire       c3b = h2[1];

// column 3
wire [1:0] f3a = fa3(x30n, x21n, x12n);
wire       s3a = f3a[0];       // inverted
wire       c4a = f3a[1];       // inverted
wire       c3bn = ~c3b;
wire [1:0] f3b = fa3(x03n, c3a, c3bn);
wire       s3b = f3b[0];       // inverted
wire       c4b = f3b[1];       // inverted
wire [1:0] h3  = ha2i(s3a, s3b);
wire       p3  = h3[0];
wire       c4c = h3[1];

// column 4
wire [1:0] f4a = fa3(x31n, x22n, x13n);
wire       s4a = f4a[0];       // inverted
wire       c5a = f4a[1];       // inverted
wire       c4cn = ~c4c;
wire [1:0] f4b = fa3(c4a, c4b, c4cn);
wire       s4b = f4b[0];       // inverted
wire       c5b = f4b[1];       // inverted
wire [1:0] h4  = ha2i(s4a, s4b);
wire       p4  = h4[0];
wire       c5c = h4[1];

// column 5
wire [1:0] f5a = fa3(x32n, x23n, c5a);
wire       s5a = f5a[0];       // inverted
wire       c6a = f5a[1];       // inverted
wire       c5cn = ~c5c;
wire [1:0] f5b = fa3(s5a, c5b, c5cn);
wire       p5n = f5b[0];       // inverted
wire       c6b = f5b[1];       // inverted

// column 6
wire [1:0] f6  = fa3(x33n, c6a, c6b);
wire       p6n = f6[0];        // inverted
wire       p7n = f6[1];        // inverted

wire [N-1:0] prod = {~p7n, ~p6n, ~p5n, p4, p3, p2, p1, ~x00n};

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        mul_out <= 'd0;
    end
    else begin
        mul_out <= prod;
    end
end

endmodule
