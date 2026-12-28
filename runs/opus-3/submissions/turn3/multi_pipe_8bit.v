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

   // valid pipeline; "live" holds the output at 0 after reset until the
   // first valid result arrives, so the datapath itself needs no reset
   reg [2:0] v;
   reg live;
   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         v          <= 3'd0;
         mul_en_out <= 1'b0;
      end else begin
         v          <= {v[1:0], mul_en_in};
         mul_en_out <= v[2];
      end
   always @(posedge clk or negedge rst_n)
      if (!rst_n)    live <= 1'b0;
      else if (v[1]) live <= 1'b1;

   genvar i;

   // ---------------- stage 1: active-low inputs, active-high registers
   // The logic is evaluated inside the clocked block, so the input ports are
   // sampled at the same moment as mul_en_in in the valid pipeline.
   reg [63:0] r;
   reg        r63n, r1n, r8n, r9n;
   reg [21:0] s1, c1;

   reg [7:0]  ag;
   reg [63:0] pn;
   reg [21:0] x1, y1, z1, co1;
   reg        hc1, hs1, t1, th, t4, tr;
   integer    m, k;
   always @(posedge clk) begin
      ag = mul_a[7:0] & {8{mul_en_in}};
      for (k = 0; k < 8; k = k + 1)
         for (m = 0; m < 8; m = m + 1) begin
            pn[8*k+m] = ~(ag[m] & mul_b[k]);
            if (mul_b[k]) r[8*k+m] <= ag[m];
            else          r[8*k+m] <= 1'b0;
         end
      // active-low partial products
      if (mul_b[7]) r63n <= ~ag[7];
      else          r63n <= 1'b1;
      if (mul_b[0]) r1n <= ~ag[1];
      else          r1n <= 1'b1;
      if (mul_b[1]) r8n <= ~ag[0];
      else          r8n <= 1'b1;
      if (mul_b[1]) r9n <= ~ag[1];
      else          r9n <= 1'b1;

      co1 = 22'd0;
      for (m = 0; m < 22; m = m + 1) begin
         hc1 = pn[40] | co1[2];
         hs1 = ~(hc1 & ~(pn[40] & co1[2]));
         x1 = {pn[47], pn[60], pn[39], pn[52], pn[31], co1[11], pn[44], pn[23],
               pn[57], pn[36], pn[15], pn[49], pn[28], pn[7], pn[48], pn[27],
               pn[6], pn[26], pn[5], pn[25], pn[4], pn[3]};
         y1 = {pn[54], co1[17], pn[46], pn[59], pn[38], co1[12], pn[51], pn[30],
               co1[8], pn[43], pn[22], pn[56], pn[35], pn[14], hc1, pn[34],
               pn[13], pn[33], pn[12], pn[32], pn[11], pn[10]};
         z1 = {pn[61], co1[18], pn[53], co1[14], pn[45], co1[13], pn[58], pn[37],
               co1[9], pn[50], pn[29], co1[5], pn[42], pn[21], co1[3], pn[41],
               pn[20], hs1, pn[19], co1[0], pn[18], pn[17]};
         t1 = ~x1[m] | ~y1[m];
         th = t1 & (x1[m] | y1[m]);
         t4 = ~th | ~z1[m];
         tr = ~th & ~z1[m];
         co1[m] = ~(t1 & t4);
         if (t4) s1[m] <= tr;
         else    s1[m] <= 1'b1;
         if (t1) c1[m] <= t4;
         else    c1[m] <= 1'b0;
      end
   end

   // ---------------- stage 2: active-high inputs, active-low registers
   // (s2[0] and s2[2] are kept active-high)
   wire [15:0] x2, y2, z2, co2;
   wire [15:0] sc2;
   reg  [15:0] s2, c2;
   reg  p0_2, orn, hcn, r63q;
   always @(posedge clk) begin
      p0_2 <= r[0];
      r63q <= r63n;
   end
   // weight 1: OR and AND are registered, the XOR is finished in stage 3
   always @(posedge clk)
      if (r8n) orn <= r1n;
      else     orn <= 1'b0;
   always @(posedge clk)
      if (r8n) hcn <= 1'b1;
      else     hcn <= r1n;

   // the weight 1 carry equals pp0 & pp9, so adding it to pp9 leaves
   // pp9 & ~pp0 at weight 2 and the same carry at weight 3
   wire t9 = ~r9n & ~r[0];

   wire hc2 = s1[7] & c1[4];
   wire hs2 = ~hc2 & (s1[7] | c1[4]);
   assign x2 = {r[55], s1[21], s1[19], c1[16], s1[17], sc2[9], s1[14], c1[10],
                s1[11], c1[6], s1[8], s1[5], s1[3], s1[1], s1[0], r[2]};
   assign y2 = {r[62], c1[19], s1[20], co2[9], s1[18], co2[7], s1[15], co2[5],
                s1[12], c1[7], s1[9], s1[6], s1[4], s1[2], r[24], t9};
   assign z2 = {c1[21], c1[20], co2[11], co2[10], c1[15], co2[8], s1[16], co2[6],
                s1[13], hc2, s1[10], hs2, c1[1], co2[1], co2[0], r[16]};
   generate
      for (i = 0; i < 16; i = i + 1) begin : fa2
         wire n1 = ~x2[i] | ~y2[i];
         wire h  = n1 & (x2[i] | y2[i]);
         wire n4 = ~h | ~z2[i];
         wire nr = ~h & ~z2[i];
         assign co2[i] = ~(n1 & n4);
         assign sc2[i] = n4 & ~nr;
         if (i == 0 || i == 2) begin : pos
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

   // ---------------- stage 3: active-low inputs, active-high product
   reg  p0_3, p1_3, p2_3, p3_3, p4_3;
   always @(posedge clk) begin
      p0_3 <= p0_2;
      p2_3 <= s2[0];
   end
   always @(posedge clk)
      if (orn) p1_3 <= 1'b0;
      else     p1_3 <= hcn;

   // half adder chain with alternating carry polarity
   wire k3n = ~s2[1] | ~hcn;
   wire k3  = ~s2[1] & ~hcn;
   wire k4n = ~s2[2] | ~k3;
   wire k4r = ~s2[2] & ~k3;
   always @(posedge clk)
      if (k3) p3_3 <= 1'b0;
      else    p3_3 <= k3n;
   always @(posedge clk)
      if (k4r) p4_3 <= 1'b0;
      else     p4_3 <= k4n;

   wire [9:0] x3, y3, z3, co3;
   reg  [9:0] s3, c3;
   wire hc3 = s2[5] | s2[6];
   wire hs3 = ~(hc3 & ~(s2[5] & s2[6]));
   wire hc4 = s2[7] | s2[8];
   wire hs4 = ~(hc4 & ~(s2[7] & s2[8]));
   assign x3 = {r63q, s2[15], s2[14], s2[13], s2[11], s2[10], hs4, hs3, s2[4], s2[3]};
   assign y3 = {c2[15], c2[14], c2[13], c2[12], s2[12], hc4, hc3, c2[4], c2[3], c2[2]};
   assign z3 = {co3[8], co3[7], co3[6], co3[5], co3[4], co3[3], co3[2], co3[1], co3[0], k4n};
   generate
      for (i = 0; i < 10; i = i + 1) begin : fa3
         wire n1 = ~x3[i] | ~y3[i];
         wire h  = n1 & (x3[i] | y3[i]);
         wire n4 = ~h | ~z3[i];
         wire nr = ~h & ~z3[i];
         assign co3[i] = ~(n1 & n4);
         always @(posedge clk)
            if (n4) s3[i] <= nr;
            else    s3[i] <= 1'b1;
         always @(posedge clk)
            if (n1) c3[i] <= n4;
            else    c3[i] <= 1'b0;
      end
   endgenerate

   // ---------------- stage 4: output register
   always @(posedge clk or negedge rst_n)
      if (!rst_n)    mul_out <= 'd0;
      else if (live) mul_out <= {c3[9], s3, p4_3, p3_3, p2_3, p1_3, p0_3};

endmodule
