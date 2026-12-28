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
   reg [12:0] s1, c1;
   reg        t9, p0_1;

   reg [63:0] pn;
   reg [12:0] x1, y1, z1;
   reg        cy, t1, th, t4, tr;
   integer    m, k;
   always @(posedge clk) begin
      for (k = 0; k < 8; k = k + 1)
         for (m = 0; m < 8; m = m + 1) begin
            pn[8*k+m] = ~(mul_a[m] & mul_b[k]);
            if (mul_b[k]) r[8*k+m] <= mul_a[m];
            else          r[8*k+m] <= 1'b0;
         end
      // weight 1 carry equals pp0 & pp9: pp9 plus that carry leaves
      // pp9 & ~pp0 at weight 2 and the same carry at weight 3
      p0_1 <= pn[0];
      if (pn[9]) t9 <= 1'b0;
      else       t9 <= pn[0];

      cy = ~((~pn[3] | ~pn[10]) &
             (~((~pn[3] | ~pn[10]) & (pn[3] | pn[10])) | ~pn[17]));
      x1 = {pn[31], pn[44], pn[23], pn[36], pn[15], pn[28], pn[7],
            pn[27], pn[6], pn[5], pn[25], pn[4], pn[3]};
      y1 = {pn[38], pn[51], pn[30], pn[43], pn[22], pn[35], pn[14],
            pn[34], pn[13], pn[12], pn[32], pn[11], pn[10]};
      z1 = {pn[45], pn[58], pn[37], pn[50], pn[29], pn[42], pn[21],
            pn[41], pn[20], pn[19], cy, pn[18], pn[17]};
      for (m = 0; m < 13; m = m + 1) begin
         t1 = ~x1[m] | ~y1[m];
         th = t1 & (x1[m] | y1[m]);
         t4 = ~th | ~z1[m];
         tr = ~th & ~z1[m];
         if (t4) s1[m] <= tr;
         else    s1[m] <= 1'b1;
         if (t1) c1[m] <= t4;
         else    c1[m] <= 1'b0;
      end
   end

   // ---------------- stage 2: active-high inputs, active-low registers
   // (s2[1] and s2[17] are kept active-high)
   wire [17:0] x2, y2, z2, co2;
   reg  [17:0] s2, c2;
   reg  p0_2, or1, hc1, r63q;
   reg  hs6, hs7, hs8, hc8;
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

   assign x2 = {r[55], r[47], r[60], r[39], c1[10], s1[12], c1[8], s1[10],
                c1[6], s1[8], s1[7], r[49], s1[4], s1[3], r[26], s1[1],
                s1[0], r[2]};
   assign y2 = {r[62], r[54], c1[12], r[46], c1[11], r[52], c1[9], s1[11],
                c1[7], s1[9], c1[4], r[56], s1[5], c1[1], r[33], s1[2],
                r[24], r[16]};
   assign z2 = {co2[16], r[61], co2[12], r[53], co2[10], r[59], co2[9], co2[8],
                co2[6], r[57], c1[5], s1[6], r[48], c1[2], r[40], co2[1],
                co2[0], t9};
   generate
      for (i = 0; i < 18; i = i + 1) begin : fa2
         wire n1 = ~x2[i] | ~y2[i];
         wire h  = n1 & (x2[i] | y2[i]);
         wire n4 = ~h | ~z2[i];
         wire nr = ~h & ~z2[i];
         assign co2[i] = ~(n1 & n4);
         if (i == 1 || i == 17) begin : pos
            always @(posedge clk)
               if (nr) s2[i] <= 1'b0;
               else    s2[i] <= n4;
         end else begin : neg
            always @(posedge clk)
               if (n4) s2[i] <= nr;
               else    s2[i] <= 1'b1;
         end
         always @(posedge clk)
            if (n1) c2[i] <= n4;
            else    c2[i] <= 1'b0;
      end
   endgenerate

   // half adders at weights 6, 7 and 8
   wire n6 = ~c1[3] | ~co2[3];
   wire r6 = ~c1[3] & ~co2[3];
   wire n7 = ~co2[5] | n6;
   wire r7 = ~co2[5] & n6;
   wire n8 = ~co2[7] | n7;
   wire r8 = ~co2[7] & n7;
   always @(posedge clk)
      if (n6) hs6 <= r6;
      else    hs6 <= 1'b1;
   always @(posedge clk)
      if (n7) hs7 <= r7;
      else    hs7 <= 1'b1;
   always @(posedge clk)
      if (n8) hs8 <= r8;
      else    hs8 <= 1'b1;
   always @(posedge clk)
      hc8 <= n8;

   // ---------------- stage 3: active-low inputs, active-high registers
   // (s3[0], c4n and the finished low product bits are active-low)
   reg  p0_3, p1_3, p2_3, p3_3, p4_3, c4n, s13q, or14, an14;
   always @(posedge clk) begin
      p0_3 <= p0_2;
      p2_3 <= s2[0];
      s13q <= s2[17];
   end
   always @(posedge clk)
      if (hc1) p1_3 <= 1'b0;
      else     p1_3 <= or1;

   wire k3n = ~s2[1] | ~hc1;
   wire k3r = ~s2[1] & ~hc1;
   wire k4n = ~s2[2] | ~k3n;
   wire k4r = ~s2[2] & ~k3n;
   always @(posedge clk)
      if (k3n) p3_3 <= k3r;
      else     p3_3 <= 1'b1;
   always @(posedge clk)
      if (k4n) p4_3 <= k4r;
      else     p4_3 <= 1'b1;
   always @(posedge clk)
      if (k3n) c4n <= 1'b1;
      else     c4n <= s2[2];

   // weight 14: the two bits are carried on as their OR and AND
   always @(posedge clk)
      if (c2[17]) or14 <= r63q;
      else        or14 <= 1'b1;
   always @(posedge clk)
      if (c2[17]) an14 <= 1'b0;
      else        an14 <= r63q;

   wire [7:0] x3, y3, z3;
   reg  [7:0] s3, c3;
   assign x3 = {s2[16], s2[14], s2[12], s2[10], s2[8], s2[6], s2[5], s2[3]};
   assign y3 = {c2[14], s2[15], s2[13], s2[11], s2[9], s2[7], hs6, s2[4]};
   assign z3 = {c2[15], c2[13], c2[11], hc8, hs8, hs7, c2[4], c2[2]};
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
