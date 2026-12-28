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

generate
if (size == 4) begin : g4
    // Output reset is held until the first clock after rst_n is released,
    // so the first pipeline stage needs no reset of its own.
    reg v;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) v <= 1'b0;
        else        v <= 1'b1;

    // inverted partial products nIJ = ~(a[I] & b[J])
    wire n10 = ~(mul_a[1] & mul_b[0]);
    wire n01 = ~(mul_a[0] & mul_b[1]);
    wire n11 = ~(mul_a[1] & mul_b[1]);
    wire n20 = ~(mul_a[2] & mul_b[0]);
    wire n02 = ~(mul_a[0] & mul_b[2]);
    wire n30 = ~(mul_a[3] & mul_b[0]);
    wire n03 = ~(mul_a[0] & mul_b[3]);
    wire n21 = ~(mul_a[2] & mul_b[1]);
    wire n12 = ~(mul_a[1] & mul_b[2]);
    wire n31 = ~(mul_a[3] & mul_b[1]);
    wire n13 = ~(mul_a[1] & mul_b[3]);
    wire n22 = ~(mul_a[2] & mul_b[2]);
    wire n32 = ~(mul_a[3] & mul_b[2]);
    wire n23 = ~(mul_a[2] & mul_b[3]);
    wire n33 = ~(mul_a[3] & mul_b[3]);

    // column 1
    wire c1 = ~(n10 | n01);
    wire o1 = ~(n10 & n01);
    // column 2
    wire x  = ~(n11 | c1);
    wire f2 = ~(n20 | n02);
    wire o2 = ~(n20 & n02);
    wire t2 = ~(o2 & x);
    wire w2 = ~(o2 | x);
    wire m2 = ~(w2 | f2);
    // both carries into column 3 share one bit; when both are high the
    // column 3 pair sum s3 (otherwise zero) carries the second one
    wire j2 = ~(f2 | c1);
    // column 3
    wire f3 = ~(n30 | n03);
    wire o3 = ~(n30 & n03);
    wire d  = ~(n21 | n12);
    wire e  = ~(n21 & n12);
    wire i3 = ~(d & x);
    // column 4
    wire y  = ~(n22 | d);
    wire f4 = ~(n31 | n13);
    wire o4 = ~(n31 & n13);
    wire t4 = ~(o4 & y);
    wire w4 = ~(o4 | y);
    wire m4 = ~(w4 | f4);
    // both carries into column 5 share one bit; when both are high the
    // column 5 pair sum u5 (otherwise zero) carries the second one
    wire j4 = ~(f4 | d);
    // column 5
    wire f5 = ~(n32 | n23);
    wire o5 = ~(n32 & n23);
    wire i5 = ~(f5 & n11);
    // column 6
    wire m6 = ~(n33 | f5);

    reg p0, p1, u2, k2n, u3, k3, s3, u4, k4n, u5, h6, g6n;
    always @(posedge clk) begin
        if (mul_b[0]) p0 <= mul_a[0]; else p0 <= 1'b0;
        if (c1)  p1  <= 1'b0; else p1  <= o1;
        if (t2)  u2  <= m2;   else u2  <= 1'b0;
        if (t2)  k2n <= j2;   else k2n <= 1'b0;
        if (f3)  u3  <= 1'b0; else u3  <= o3;
        k3 <= f3;
        if (e)   s3  <= i3;   else s3  <= 1'b0;
        if (t4)  u4  <= m4;   else u4  <= 1'b0;
        if (t4)  k4n <= j4;   else k4n <= 1'b0;
        if (o5)  u5  <= i5;   else u5  <= 1'b0;
        h6 <= m6;
        if (n23) g6n <= 1'b1; else g6n <= n32;
    end

    wire k2 = ~k2n;
    wire k4 = ~k4n;

    // column 3 full adder
    wire a1 = ~(u3 & s3);
    wire a2 = ~(~(u3 & a1) & ~(s3 & a1));
    wire a3 = ~(a2 & k2);
    wire r3 = ~(~(a2 & a3) & ~(k2 & a3));
    wire c3 = ~(a1 & a3);
    // column 4 adder, all three inputs high never occurs
    wire b1 = ~(u4 & k3);
    wire b2 = ~(u4 | k3);
    wire b3 = ~b2;
    wire b4 = ~(b3 & c3);
    wire b5 = ~(b3 | c3);
    wire c4 = ~(b1 & b4);
    wire r4 = ~(b5 | c4);
    // column 5 full adder
    wire e1 = ~(u5 & k4);
    wire e2 = ~(~(u5 & e1) & ~(k4 & e1));
    wire e3 = ~(e2 & c4);
    wire r5 = ~(~(e2 & e3) & ~(c4 & e3));
    wire c5 = ~(e1 & e3);
    // columns 6 and 7
    wire q1 = ~(h6 & c5);
    wire r6 = ~(~(h6 & q1) & ~(c5 & q1));
    wire r7 = ~(g6n & q1);

    always @(posedge clk or negedge v)
        if (!v) mul_out <= 8'd0;
        else    mul_out <= {r7, r6, r5, r4, r3, u2, p1, p0};
end
else begin : gen
    wire [N-1:0] mul_a_extend = {{size{1'b0}}, mul_a};
    wire [N-1:0] mul_result [size-1:0];
    reg  [N-1:0] sum_tmp1;
    reg  [N-1:0] sum_tmp2;
    genvar i;
    for (i = 0; i < size; i = i + 1) begin : add
        assign mul_result[i] = mul_b[i] ? mul_a_extend << i : 'd0;
    end
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            sum_tmp1 <= 'd0;
            sum_tmp2 <= 'd0;
            mul_out  <= 'd0;
        end
        else begin
            sum_tmp1 <= mul_result[0] + mul_result[1];
            sum_tmp2 <= mul_result[2] + mul_result[3];
            mul_out  <= sum_tmp1 + sum_tmp2;
        end
end
endgenerate

endmodule
