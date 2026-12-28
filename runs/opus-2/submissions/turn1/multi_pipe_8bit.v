`timescale 1ns/1ns

// Full adder in shared-NAND form
module mp_fa(input a, input b, input c, output s, output co);
    wire n1, p, n2;
    assign n1 = ~(a & b);
    assign p  = ~(~(a & n1) & ~(b & n1));
    assign n2 = ~(p & c);
    assign s  = ~(~(p & n2) & ~(c & n2));
    assign co = ~(n1 & n2);
endmodule

// Half adder
module mp_ha(input a, input b, output s, output co);
    wire n;
    assign n  = ~(a & b);
    assign s  = n & (a | b);
    assign co = ~n;
endmodule

// Radix-4 digit multiple: m = d * a, with t = 3 * a
module mp_digit(input [7:0] a, input [9:0] t, input [1:0] d, output [9:0] m);
    wire n3, s3, s2, s1;
    assign n3 = ~(d[1] & d[0]);
    assign s3 = ~n3;
    assign s2 = d[1] & ~d[0];
    assign s1 = d[0] & ~d[1];

    assign m[0] = a[0] & d[0];
    genvar i;
    generate
        for (i = 1; i < 8; i = i + 1) begin : g_m
            assign m[i] = ~(~((t[i] & s3) | (a[i-1] & s2)) & ~(a[i] & s1));
        end
    endgenerate
    assign m[8] = (t[8] & s3) | (a[7] & s2);
    assign m[9] = t[9] & s3;
endmodule

// y = x + m, the result always fits in 10 bits
module mp_row(input [7:0] x, input [9:0] m, output [9:0] y);
    wire [9:1] c;
    mp_ha h0(.a(x[0]), .b(m[0]), .s(y[0]), .co(c[1]));
    genvar i;
    generate
        for (i = 1; i < 8; i = i + 1) begin : g_r
            mp_fa f(.a(x[i]), .b(m[i]), .c(c[i]), .s(y[i]), .co(c[i+1]));
        end
    endgenerate
    mp_ha h8(.a(m[8]), .b(c[8]), .s(y[8]), .co(c[9]));
    assign y[9] = m[9] | c[9];
endmodule

module multi_pipe_8bit#(
    parameter size = 8
)(
          clk,
          rst_n,
          mul_a,
          mul_b,
          mul_en_in,

          mul_en_out,
          mul_out
);

   input clk;
   input rst_n;
   input mul_en_in;
   input [size-1:0] mul_a;
   input [size-1:0] mul_b;

   output reg mul_en_out;
   output reg [size*2-1:0] mul_out;

   reg [2:0] en_q;
   // operand a is stored inverted and gated by the enable (idle => a = 0)
   reg [7:0] an1, an2, an3;
   reg [7:0] b1, b2, b3;

   wire [7:0] a;
   assign a = ~an3;

   // t = 3 * a
   wire [9:0] t;
   wire [8:3] c;
   assign t[0] = a[0];
   assign t[1] = a[1] ^ a[0];
   assign t[2] = a[2] ^ (a[1] & ~a[0]);
   assign c[3] = a[1] & (a[2] | a[0]);
   genvar i;
   generate
       for (i = 3; i < 8; i = i + 1) begin : g_t
           mp_fa f(.a(a[i]), .b(a[i-1]), .c(c[i]), .s(t[i]), .co(c[i+1]));
       end
   endgenerate
   mp_ha ht(.a(a[7]), .b(c[8]), .s(t[8]), .co(t[9]));

   wire [9:0] m0, m1, m2, m3;
   mp_digit d0(.a(a), .t(t), .d(b3[1:0]), .m(m0));
   mp_digit d1(.a(a), .t(t), .d(b3[3:2]), .m(m1));
   mp_digit d2(.a(a), .t(t), .d(b3[5:4]), .m(m2));
   mp_digit d3(.a(a), .t(t), .d(b3[7:6]), .m(m3));

   wire [9:0] y1, y2, y3;
   mp_row r1(.x(m0[9:2]), .m(m1), .y(y1));
   mp_row r2(.x(y1[9:2]), .m(m2), .y(y2));
   mp_row r3(.x(y2[9:2]), .m(m3), .y(y3));

   wire [15:0] product;
   assign product = {y3, y2[1:0], y1[1:0], m0[1:0]};

   always @(posedge clk or negedge rst_n)
       if (!rst_n) begin
           en_q       <= 3'b000;
           mul_en_out <= 1'b0;
           an1        <= 8'hff;
           an2        <= 8'hff;
           an3        <= 8'hff;
           b1         <= 8'h00;
           b2         <= 8'h00;
           b3         <= 8'h00;
           mul_out    <= 'd0;
       end
       else begin
           en_q       <= {en_q[1:0], mul_en_in};
           mul_en_out <= en_q[2];
           an1        <= ~(mul_a & {8{mul_en_in}});
           an2        <= an1;
           an3        <= an2;
           b1         <= mul_b;
           b2         <= b1;
           b3         <= b2;
           mul_out    <= product;
       end

endmodule
