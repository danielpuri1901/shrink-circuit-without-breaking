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
   output [size*2-1:0] mul_out;

   // valid pipeline; the product is gated by mul_en_out at the output,
   // so the datapath needs neither a reset nor operand gating
   reg [2:0] v;
   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         v          <= 3'd0;
         mul_en_out <= 1'b0;
      end else begin
         v          <= {v[1:0], mul_en_in};
         mul_en_out <= v[2];
      end

   genvar i;

   // ---------------- stage 1: active-low inputs, active-high registers
   // Evaluated inside the clocked block so that the input ports are
   // sampled at the same moment as mul_en_in.
   reg [63:0] r;
   reg [7:0]  s1, c1;        // full adders
   reg [10:0] hq, gn;        // first halves of adders finished in stage 2
   reg        t9, p0_1, t18, t36, x7, g3;

   reg [63:0] pn;
   reg [7:0]  x1, y1, z1;
   reg [10:0] xa, ya;
   reg        t1, th, t4, tr, ho, ha, o7, a7;
   integer    m, k;
   always @(posedge clk) begin
      for (k = 0; k < 8; k = k + 1)
         for (m = 0; m < 8; m = m + 1) begin
            pn[8*k+m] = ~(mul_a[m] & mul_b[k]);
            if (mul_b[k]) r[8*k+m] <= mul_a[m];
            else          r[8*k+m] <= 1'b0;
         end
      p0_1 <= pn[0];
      // The carry of a mirrored pair (i,i+1),(i+1,i) equals the AND of the
      // two neighbouring diagonal products, so adding it to the diagonal
      // product needs no half adder.
      if (pn[9])  t9 <= 1'b0;
      else        t9 <= pn[0];
      if (pn[18]) t18 <= 1'b0;
      else        t18 <= pn[9];
      if (pn[36]) t36 <= 1'b0;
      else        t36 <= pn[27];
      o7 = ~(pn[28] & pn[35]);
      a7 = ~(pn[28] | pn[35]);
      if (a7) x7 <= 1'b0;
      else    x7 <= o7;
      g3 <= a7;

      x1 = {pn[31], pn[44], pn[23], pn[15], pn[7],  pn[27], pn[6],  pn[5]};
      y1 = {pn[38], pn[51], pn[30], pn[22], pn[14], pn[34], pn[13], pn[12]};
      z1 = {pn[45], pn[58], pn[37], pn[29], pn[21], pn[41], pn[20], pn[19]};
      for (m = 0; m < 8; m = m + 1) begin
         t1 = ~x1[m] | ~y1[m];
         th = t1 & (x1[m] | y1[m]);
         t4 = ~th | ~z1[m];
         tr = ~th & ~z1[m];
         if (t4) s1[m] <= tr;
         else    s1[m] <= 1'b1;
         if (t1) c1[m] <= t4;
         else    c1[m] <= 1'b0;
      end

      xa = {pn[55], pn[47], pn[39], pn[52], pn[43], pn[42], pn[26],
            pn[25], pn[4], pn[3], pn[2]};
      ya = {pn[62], pn[54], pn[46], pn[59], pn[50], pn[49], pn[33],
            pn[32], pn[11], pn[24], pn[16]};
      for (m = 0; m < 11; m = m + 1) begin
         ho = ~(xa[m] & ya[m]);
         ha = ~(xa[m] | ya[m]);
         if (ha) hq[m] <= 1'b0;
         else    hq[m] <= ho;
         if (xa[m]) gn[m] <= 1'b1;
         else       gn[m] <= ya[m];
      end
   end

   // ---------------- stage 2: active-high inputs, active-low registers
   // (ss[1], ss[2], ss[3], ss[10] and x3q are kept active-high)
   reg  p0_2, or1, hc1, r63q, x3q, g1n, hs6;
   always @(posedge clk) begin
      p0_2 <= p0_1;
      r63q <= r[63];
   end
   // weight 1: OR and AND are registered, the XOR is finished in stage 3
   always @(posedge clk)
      if (r[8]) or1 <= 1'b1;
      else      or1 <= r[1];
   always @(posedge clk)
      if (r[8]) hc1 <= r[1];
      else      hc1 <= 1'b0;

   // weight 3 mirrored pair
   wire n3 = ~(r[10] & r[17]);
   wire o3 = ~(r[10] | r[17]);
   always @(posedge clk)
      if (o3) x3q <= 1'b0;
      else    x3q <= n3;
   always @(posedge clk)
      g1n <= n3;

   wire [10:0] zs, cs;
   reg  [10:0] ss, csn;
   wire [9:0]  xu, yu, zu, cu;
   reg  [9:0]  su, cun;

   // half adder at weight 6
   wire n6 = ~c1[0] | ~cs[4];
   wire r6 = ~c1[0] & ~cs[4];
   always @(posedge clk)
      if (n6) hs6 <= r6;
      else    hs6 <= 1'b1;

   // second halves of the split adders
   assign zs = {cs[9], r[61], r[53], s1[7], cs[5], cu[1], r[40],
                cs[1], t18, cs[0], t9};
   generate
      for (i = 0; i < 11; i = i + 1) begin : fs2
         wire n4 = ~(hq[i] & zs[i]);
         wire nr = ~(hq[i] | zs[i]);
         assign cs[i] = ~(gn[i] & n4);
         if (i == 1 || i == 2 || i == 3 || i == 10) begin : pos
            always @(posedge clk)
               if (nr) ss[i] <= 1'b0;
               else    ss[i] <= n4;
         end else begin : neg
            always @(posedge clk)
               if (n4) ss[i] <= nr;
               else    ss[i] <= 1'b1;
         end
         always @(posedge clk)
            if (gn[i]) csn[i] <= n4;
            else       csn[i] <= 1'b0;
      end
   endgenerate

   // complete adders
   assign xu = {r[60], c1[5], c1[4], s1[5], s1[4], r[57], s1[3], r[56],
                s1[1], s1[0]};
   assign yu = {c1[7], c1[6], g3, s1[6], c1[3], t36, c1[1], x7,
                s1[2], cs[2]};
   assign zu = {cs[7], cu[6], cu[4], cs[6], cu[3], cu[2], c1[2], ~n6,
                r[48], cs[3]};
   generate
      for (i = 0; i < 10; i = i + 1) begin : fa2
         wire n1 = ~xu[i] | ~yu[i];
         wire h  = n1 & (xu[i] | yu[i]);
         wire n4 = ~h | ~zu[i];
         wire nr = ~h & ~zu[i];
         assign cu[i] = ~(n1 & n4);
         always @(posedge clk)
            if (n4) su[i] <= nr;
            else    su[i] <= 1'b1;
         always @(posedge clk)
            if (n1) cun[i] <= n4;
            else    cun[i] <= 1'b0;
      end
   endgenerate

   // ---------------- stage 3: active-low inputs, active-high registers
   // (s3[0], c4n and the finished low product bits are active-low)
   reg  p0_3, p1_3, p2_3, p3_3, p4_3, c4n, s13q, or14, an14;
   always @(posedge clk) begin
      p0_3 <= p0_2;
      p2_3 <= ss[0];
      s13q <= ss[10];
   end
   always @(posedge clk)
      if (hc1) p1_3 <= 1'b0;
      else     p1_3 <= or1;

   // weights 3 and 4: active-high inputs
   wire a1 = ~ss[1] | ~x3q;
   wire ah = a1 & (ss[1] | x3q);
   wire a4 = ~ah | ~hc1;
   wire ar = ~ah & ~hc1;
   wire ac = ~(a1 & a4);
   always @(posedge clk)
      if (a4) p3_3 <= ar;
      else    p3_3 <= 1'b1;

   wire b1 = ~ss[2] | ~ss[3];
   wire bh = b1 & (ss[2] | ss[3]);
   wire b4 = ~bh | ~ac;
   wire br = ~bh & ~ac;
   always @(posedge clk)
      if (b4) p4_3 <= br;
      else    p4_3 <= 1'b1;
   always @(posedge clk)
      if (b1) c4n <= b4;
      else    c4n <= 1'b0;

   // weight 14: the two bits are carried on as their OR and AND
   always @(posedge clk)
      if (csn[10]) or14 <= r63q;
      else         or14 <= 1'b1;
   always @(posedge clk)
      if (csn[10]) an14 <= 1'b0;
      else         an14 <= r63q;

   wire [7:0] x3, y3, z3;
   reg  [7:0] s3, c3;
   assign x3 = {ss[9], ss[8], ss[7], su[6], ss[6], ss[5], su[1], ss[4]};
   assign y3 = {csn[8], su[9], su[8], su[7], su[4], su[2], hs6, su[0]};
   assign z3 = {cun[9], cun[8], cun[7], cun[5], su[5], su[3], cun[0], g1n};
   generate
      for (i = 0; i < 8; i = i + 1) begin : fa3
         wire n1 = ~x3[i] | ~y3[i];
         wire h  = n1 & (x3[i] | y3[i]);
         wire n4 = ~h | ~z3[i];
         wire nr = ~h & ~z3[i];
         if (i == 0) begin : pos
            always @(posedge clk)
               if (nr) s3[i] <= 1'b0;
               else    s3[i] <= n4;
         end else begin : neg
            always @(posedge clk)
               if (n4) s3[i] <= nr;
               else    s3[i] <= 1'b1;
         end
         always @(posedge clk)
            if (n1) c3[i] <= n4;
            else    c3[i] <= 1'b0;
      end
   endgenerate

   // ---------------- stage 4: carry chain, active-low product registers
   reg  [4:0] ql;
   reg        q5, q14, q15;
   reg  [7:0] s4;
   always @(posedge clk)
      ql <= {p4_3, p3_3, p2_3, ~p1_3, p0_3};

   wire k5n = ~s3[0] | ~c4n;
   wire k5  = ~s3[0] & ~c4n;
   always @(posedge clk)
      if (k5n) q5 <= k5;
      else     q5 <= 1'b1;

   wire [7:0] x4, y4, z4, co4;
   assign x4 = {s13q, s3[7:1]};
   assign y4 = c3;
   assign z4 = {co4[6:0], k5};
   generate
      for (i = 0; i < 8; i = i + 1) begin : fa4
         wire n1 = ~x4[i] | ~y4[i];
         wire h  = n1 & (x4[i] | y4[i]);
         wire n4 = ~h | ~z4[i];
         wire nr = ~h & ~z4[i];
         assign co4[i] = ~(n1 & n4);
         always @(posedge clk)
            if (n4) s4[i] <= nr;
            else    s4[i] <= 1'b1;
      end
   endgenerate

   wire h14 = or14 & ~an14;
   wire n14 = ~h14 | ~co4[7];
   wire r14 = ~h14 & ~co4[7];
   always @(posedge clk)
      if (n14) q14 <= r14;
      else     q14 <= 1'b1;
   always @(posedge clk)
      if (an14) q15 <= 1'b0;
      else      q15 <= n14;

   wire en_n = ~mul_en_out;
   assign mul_out = ~({q15, q14, s4, q5, ql} | {16{en_n}});

endmodule
