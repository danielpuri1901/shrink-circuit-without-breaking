`timescale 1ns/1ns
// NOTE: not synthesized or simulated here, so the cell count is unmeasured.
// I found no version with a provably lower gate count. The only change from the
// 98-cell version is that the three second-stage XORs reuse their carry NAND as
// (a | b) & ~(a & b), which may map smaller or may tie. Compare with stat.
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
    // both carries into column 3 share one bit (k2); when both are high the
    // column 3 pair sum s3 (otherwise zero) carries the second one
    wire j2 = ~(f2 | c1);
    wire k2 = ~(t2 & j2);
    // column 3
    wire f3 = ~(n30 | n03);
    wire o3 = ~(n30 & n03);
    wire d  = ~(n21 | n12);
    wire e  = ~(n21 & n12);
    wire i3 = ~(d & x);
    wire s3n = ~(e & i3);
    wire g3 = ~(s3n & k2);
    wire h3 = ~(s3n | k2);
    // column 4
    wire y  = ~(n22 | d);
    wire f4 = ~(n31 | n13);
    wire o4 = ~(n31 & n13);
    wire t4 = ~(o4 & y);
    wire w4 = ~(o4 | y);
    wire m4 = ~(w4 | f4);
    wire u4n = ~(t4 & m4);
    // both carries into column 5 share one bit (k4); when both are high the
    // column 5 pair sum u5 (otherwise zero) carries the second one
    wire j4 = ~(f4 | d);
    wire k4 = ~(t4 & j4);
    // column 5
    wire f5 = ~(n32 | n23);
    wire o5 = ~(n32 & n23);
    wire i5 = ~(f5 & n11);
    wire u5n = ~(o5 & i5);
    wire g5 = ~(u5n & k4);
    wire h5 = ~(u5n | k4);

    // x3 = s3 ^ k2, a1 = ~(s3 & k2), b3 = u4 | f3, b1 = ~(u4 & f3),
    // x5 = u5 ^ k4, e1 = ~(u5 & k4)
    reg p0, p1, u2, u3, x3, a1, b3, b1, x5, e1, h6, g6n;
    always @(posedge clk) begin
        if (mul_b[0]) p0 <= mul_a[0]; else p0 <= 1'b0;
        if (c1)  p1  <= 1'b0; else p1  <= o1;
        if (t2)  u2  <= m2;   else u2  <= 1'b0;
        if (f3)  u3  <= 1'b0; else u3  <= o3;
        if (g3)  x3  <= h3;   else x3  <= 1'b1;
        if (k2)  a1  <= s3n;  else a1  <= 1'b1;
        if (u4n) b3  <= f3;   else b3  <= 1'b1;
        if (f3)  b1  <= u4n;  else b1  <= 1'b1;
        if (g5)  x5  <= h5;   else x5  <= 1'b1;
        if (k4)  e1  <= u5n;  else e1  <= 1'b1;
        if (n33) h6  <= 1'b0; else h6  <= n22;
        if (n33) g6n <= 1'b1; else g6n <= n22;
    end

    // column 3
    wire a3 = ~(x3 & u3);
    wire z3 = ~(x3 | u3);
    wire r3 = ~(z3 | ~a3);
    wire c3 = ~(a1 & a3);
    // column 4, all three inputs high never occurs
    wire b4 = ~(b3 & c3);
    wire b5 = ~(b3 | c3);
    wire c4 = ~(b1 & b4);
    wire r4 = ~(b5 | c4);
    // column 5
    wire e3 = ~(x5 & c4);
    wire z5 = ~(x5 | c4);
    wire r5 = ~(z5 | ~e3);
    wire c5 = ~(e1 & e3);
    // columns 6 and 7
    wire q1 = ~(h6 & c5);
    wire z6 = ~(h6 | c5);
    wire r6 = ~(z6 | ~q1);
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
