`timescale 1ns/1ns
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

   reg [2:0] en_pipe;
   reg [size-1:0] a_reg;
   reg [size-1:0] b_reg;
   reg [size*2-1:0] prod_reg;
   reg [size*2-1:0] sum_reg;

   wire [size*2-1:0] prod_comb;
   wire [7:0] r0, r1, r2, r3, r4, r5, r6, r7;

   wire s6a, k7a, s7b, s7c, k8b, k8c, s8d, s8e, k9d, k9e, s9f, k10f;
   wire s4g, k5g, s5h, k6h, s5i, k6i, s6j, k7j, s6k, k7k, s7l, k8l, s7m, k8m;
   wire s8n, k9n, s8o, k9o, s9p, k10p, s9q, k10q, s10r, k11r, s10s, k11s, s11t, k12t;
   wire s3u, k4u, s4v, k5v, s5w, k6w, s6x, k7x, s7y, k8y, s8z, k9z, s9a, k10a;
   wire s10b, k11b, s11c, k12c, s12d, k13d;
   wire s2e, k3e, t3, u4, t4, u5, t5, u6, t6, u7, t7, u8, t8, u9, t9, u10,
        t10, u11, t11, u12, t12, u13, t13, u14;

   wire [14:0] X, Y;
   wire [15:0] cy;
   wire [14:0] fp;

   assign r0 = a_reg & {size{b_reg[0]}};
   assign r1 = a_reg & {size{b_reg[1]}};
   assign r2 = a_reg & {size{b_reg[2]}};
   assign r3 = a_reg & {size{b_reg[3]}};
   assign r4 = a_reg & {size{b_reg[4]}};
   assign r5 = a_reg & {size{b_reg[5]}};
   assign r6 = a_reg & {size{b_reg[6]}};
   assign r7 = a_reg & {size{b_reg[7]}};

   // Stage 1 (Dadda reduction to height 6)
   assign s6a = r2[4] ^ r3[3];
   assign k7a = r2[4] & r3[3];
   assign s7b = r0[7] ^ r1[6] ^ r2[5];
   assign k8b = (r0[7] & r1[6]) | (r2[5] & (r0[7] ^ r1[6]));
   assign s7c = r3[4] ^ r4[3];
   assign k8c = r3[4] & r4[3];
   assign s8d = r1[7] ^ r2[6] ^ r3[5];
   assign k9d = (r1[7] & r2[6]) | (r3[5] & (r1[7] ^ r2[6]));
   assign s8e = r4[4] ^ r5[3];
   assign k9e = r4[4] & r5[3];
   assign s9f = r2[7] ^ r3[6] ^ r4[5];
   assign k10f = (r2[7] & r3[6]) | (r4[5] & (r2[7] ^ r3[6]));

   // Stage 2 (reduction to height 4)
   assign s4g = r0[4] ^ r1[3];
   assign k5g = r0[4] & r1[3];
   assign s5h = r0[5] ^ r1[4] ^ r2[3];
   assign k6h = (r0[5] & r1[4]) | (r2[3] & (r0[5] ^ r1[4]));
   assign s5i = r3[2] ^ r4[1];
   assign k6i = r3[2] & r4[1];
   assign s6j = r0[6] ^ r1[5] ^ r4[2];
   assign k7j = (r0[6] & r1[5]) | (r4[2] & (r0[6] ^ r1[5]));
   assign s6k = r5[1] ^ r6[0] ^ s6a;
   assign k7k = (r5[1] & r6[0]) | (s6a & (r5[1] ^ r6[0]));
   assign s7l = r5[2] ^ r6[1] ^ r7[0];
   assign k8l = (r5[2] & r6[1]) | (r7[0] & (r5[2] ^ r6[1]));
   assign s7m = k7a ^ s7b ^ s7c;
   assign k8m = (k7a & s7b) | (s7c & (k7a ^ s7b));
   assign s8n = r6[2] ^ r7[1] ^ s8d;
   assign k9n = (r6[2] & r7[1]) | (s8d & (r6[2] ^ r7[1]));
   assign s8o = s8e ^ k8b ^ k8c;
   assign k9o = (s8e & k8b) | (k8c & (s8e ^ k8b));
   assign s9p = r5[4] ^ r6[3] ^ r7[2];
   assign k10p = (r5[4] & r6[3]) | (r7[2] & (r5[4] ^ r6[3]));
   assign s9q = s9f ^ k9d ^ k9e;
   assign k10q = (s9f & k9d) | (k9e & (s9f ^ k9d));
   assign s10r = r3[7] ^ r4[6] ^ r5[5];
   assign k11r = (r3[7] & r4[6]) | (r5[5] & (r3[7] ^ r4[6]));
   assign s10s = r6[4] ^ r7[3] ^ k10f;
   assign k11s = (r6[4] & r7[3]) | (k10f & (r6[4] ^ r7[3]));
   assign s11t = r4[7] ^ r5[6] ^ r6[5];
   assign k12t = (r4[7] & r5[6]) | (r6[5] & (r4[7] ^ r5[6]));

   // Stage 3 (reduction to height 3)
   assign s3u = r0[3] ^ r1[2];
   assign k4u = r0[3] & r1[2];
   assign s4v = r2[2] ^ r3[1] ^ r4[0];
   assign k5v = (r2[2] & r3[1]) | (r4[0] & (r2[2] ^ r3[1]));
   assign s5w = r5[0] ^ s5h ^ s5i;
   assign k6w = (r5[0] & s5h) | (s5i & (r5[0] ^ s5h));
   assign s6x = s6j ^ s6k ^ k6h;
   assign k7x = (s6j & s6k) | (k6h & (s6j ^ s6k));
   assign s7y = s7l ^ s7m ^ k7j;
   assign k8y = (s7l & s7m) | (k7j & (s7l ^ s7m));
   assign s8z = s8n ^ s8o ^ k8l;
   assign k9z = (s8n & s8o) | (k8l & (s8n ^ s8o));
   assign s9a = s9p ^ s9q ^ k9n;
   assign k10a = (s9p & s9q) | (k9n & (s9p ^ s9q));
   assign s10b = s10r ^ s10s ^ k10p;
   assign k11b = (s10r & s10s) | (k10p & (s10r ^ s10s));
   assign s11c = r7[4] ^ s11t ^ k11r;
   assign k12c = (r7[4] & s11t) | (k11r & (r7[4] ^ s11t));
   assign s12d = r5[7] ^ r6[6] ^ r7[5];
   assign k13d = (r5[7] & r6[6]) | (r7[5] & (r5[7] ^ r6[6]));

   // Stage 4 (reduction to height 2)
   assign s2e = r1[1] ^ r2[0];
   assign k3e = r1[1] & r2[0];
   assign t3 = r2[1] ^ r3[0] ^ s3u;
   assign u4 = (r2[1] & r3[0]) | (s3u & (r2[1] ^ r3[0]));
   assign t4 = s4g ^ s4v ^ k4u;
   assign u5 = (s4g & s4v) | (k4u & (s4g ^ s4v));
   assign t5 = k5g ^ s5w ^ k5v;
   assign u6 = (k5g & s5w) | (k5v & (k5g ^ s5w));
   assign t6 = k6i ^ s6x ^ k6w;
   assign u7 = (k6i & s6x) | (k6w & (k6i ^ s6x));
   assign t7 = k7k ^ s7y ^ k7x;
   assign u8 = (k7k & s7y) | (k7x & (k7k ^ s7y));
   assign t8 = k8m ^ s8z ^ k8y;
   assign u9 = (k8m & s8z) | (k8y & (k8m ^ s8z));
   assign t9 = k9o ^ s9a ^ k9z;
   assign u10 = (k9o & s9a) | (k9z & (k9o ^ s9a));
   assign t10 = k10q ^ s10b ^ k10a;
   assign u11 = (k10q & s10b) | (k10a & (k10q ^ s10b));
   assign t11 = k11s ^ s11c ^ k11b;
   assign u12 = (k11s & s11c) | (k11b & (k11s ^ s11c));
   assign t12 = k12t ^ s12d ^ k12c;
   assign u13 = (k12t & s12d) | (k12c & (k12t ^ s12d));
   assign t13 = r6[7] ^ r7[6] ^ k13d;
   assign u14 = (r6[7] & r7[6]) | (k13d & (r6[7] ^ r7[6]));

   // Final carry-propagate addition of the two remaining rows
   wire [14:0] X_row;
   wire [14:0] Y_row;
   assign X = {r7[7], t13, t12, t11, t10, t9, t8, t7, t6, t5, t4, t3, r0[2], r0[1], r0[0]};
   assign Y = {u14, u13, u12, u11, u10, u9, u8, u7, u6, u5, u4, k3e, s2e, r1[0], 1'b0};

   assign cy[0] = 1'b0;
   genvar g;
   generate
      for (g = 0; g < 15; g = g + 1) begin
         assign fp[g] = X[g] ^ Y[g] ^ cy[g];
         assign cy[g+1] = (X[g] & Y[g]) | (cy[g] & (X[g] ^ Y[g]));
      end
   endgenerate

   assign prod_comb = {cy[15], fp};

   always @(posedge clk or negedge rst_n)
       if (!rst_n) begin
          en_pipe    <= 'd0;
          mul_en_out <= 'd0;
          a_reg      <= 'd0;
          b_reg      <= 'd0;
          prod_reg   <= 'd0;
          sum_reg    <= 'd0;
          mul_out    <= 'd0;
       end
       else begin
          en_pipe    <= {en_pipe[1:0], mul_en_in};
          mul_en_out <= en_pipe[2];
          a_reg      <= mul_a;
          b_reg      <= mul_en_in ? mul_b : 'd0;
          prod_reg   <= prod_comb;
          sum_reg    <= prod_reg;
          mul_out    <= sum_reg;
       end

endmodule
