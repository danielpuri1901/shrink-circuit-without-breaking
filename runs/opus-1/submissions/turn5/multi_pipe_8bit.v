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

   // The enable chain and the output are reset asynchronously. The output only
   // loads for a valid slot or the slot right after one (which carries 0), so
   // the data registers need no reset of their own.
   reg [2:0] en_q;
   wire [15:0] p;
   wire idle;
   assign idle = ~en_q[2] & ~mul_en_out;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         en_q       <= 3'd0;
         mul_en_out <= 1'b0;
      end
      else begin
         en_q       <= {en_q[1:0], mul_en_in};
         mul_en_out <= en_q[2];
      end

   always @(posedge clk or negedge rst_n)
      if (!rst_n)
         mul_out <= 'd0;
      else if (!idle)
         mul_out <= p;

   // Stage 1: operands, a = 0 in a disabled slot
   reg [7:0] x, y;
   always @(posedge clk)
      if (!mul_en_in) x <= 8'd0;
      else            x <= mul_a;
   always @(posedge clk)
      y <= mul_b;

   // full adder, {carry, sum}
   function [1:0] fa(input a, input b, input c);
      reg n1, h, n4;
      begin
         n1 = ~(a & b);
         h  = ~(~(a & n1) & ~(b & n1));
         n4 = ~(h & c);
         fa = {~(n1 & n4), ~(~(h & n4) & ~(c & n4))};
      end
   endfunction

   // full adder for a registered sum, {carry, clear, data}
   function [2:0] fr(input a, input b, input c);
      reg n1, h, n4;
      begin
         n1 = ~(a & b);
         h  = ~(~(a & n1) & ~(b & n1));
         n4 = ~(h & c);
         fr = {~(n1 & n4), ~h & ~c, n4};
      end
   endfunction

   // digit (0, 1, 2) + z, {carry, sum}; digit is given as an = ~two, b = one
   function [1:0] dg(input an, input b, input z);
      reg n;
      begin
         n  = ~(b & z);
         dg = {~(an & n), ~(~(b & n) & ~(z & n))};
      end
   endfunction

   // same for a registered sum, {carry, clear, data}
   function [2:0] dr(input an, input b, input z);
      reg n;
      begin
         n  = ~(b & z);
         dr = {~(an & n), ~b & ~z, n};
      end
   endfunction

   // Stage 2: row j selects 0, x, y or x + y (low j bits)
   wire [7:0] sn;
   wire [7:0] nc;
   wire [7:0] px, py, tn;
   wire [63:0] T;
   reg  [7:1] An, B;
   reg  p0a;

   assign nc[0] = 1'b1;
   assign nc[1] = tn[0];
   assign sn[0] = ~(px[0] | py[0]);
   assign sn[7] = 1'b1;

   always @(posedge clk)
      if (!y[0]) p0a <= 1'b0;
      else       p0a <= x[0];

   genvar i, j;
   generate
      for (j = 0; j < 8; j = j + 1) begin : row
         wire m;
         assign m     = ~(x[j] | y[j]);
         assign px[j] = ~(x[j] | m);
         assign py[j] = ~(y[j] | m);
         assign tn[j] = ~(x[j] & y[j]);
         if (j > 0 && j < 7) begin : add
            wire hn, q;
            assign hn      = ~(px[j] | py[j]);
            assign q       = ~(hn | nc[j]);
            assign sn[j]   = ~(~(hn | q) | ~(nc[j] | q));
            assign nc[j+1] = ~(~tn[j] | q);
         end
         if (j > 0) begin : dig
            always @(posedge clk)
               if (tn[j]) An[j] <= 1'b1;
               else       An[j] <= nc[j];
            always @(posedge clk)
               if (tn[j]) B[j] <= 1'b0;
               else       B[j] <= nc[j];
         end
         for (i = 0; i < 8; i = i + 1) begin : col
            if (i < j) begin : sel
               reg  tq;
               wire r;
               assign r = ~sn[i] & ~tn[j];
               always @(posedge clk)
                  if (r) tq <= 1'b1;
                  else   tq <= ~(~(y[i] & py[j]) & ~(x[i] & px[j]));
               assign T[j*8+i] = tq;
            end
            else begin : none
               assign T[j*8+i] = 1'b0;
            end
         end
      end
   endgenerate

   // Stage 3: low columns finished, high columns partly compressed
   wire g1, g2, g3, c3, c4, z4, c5a, c5b, u5, c6a, c6b, u6, z6;
   wire c7a, c7b, c7c, u7a, u7b, c8a, c8b, c9a, c10a, c11a;
   wire [10:0] clr, dat;
   reg  [10:0] sq;

   assign {g1, clr[0], dat[0]} = dr(An[1], B[1], T[16]);

   assign {c3, clr[1], dat[1]} = fr(T[17], T[24], g1);

   assign {c4, z4} = fa(T[25], T[32], c3);
   assign {g2, clr[2], dat[2]} = dr(An[2], B[2], z4);

   assign {c5a, u5} = fa(T[26], T[33], T[40]);
   assign {c5b, clr[3], dat[3]} = fr(u5, c4, g2);

   assign {c6a, u6} = fa(T[34], T[41], T[48]);
   assign {c6b, z6} = fa(u6, c5a, c5b);
   assign {g3, clr[4], dat[4]} = dr(An[3], B[3], z6);

   assign {c7a, u7a} = fa(T[35], T[42], T[49]);
   assign {c7b, u7b} = fa(T[56], c6a, u7a);
   assign {c7c, clr[5], dat[5]} = fr(u7b, c6b, g3);

   assign {c8a, clr[6], dat[6]} = fr(T[43], T[50], T[57]);
   assign {c8b, clr[7], dat[7]} = fr(c7a, c7b, c7c);

   assign {c9a,  clr[8],  dat[8]}  = fr(T[44], T[51], T[58]);
   assign {c10a, clr[9],  dat[9]}  = fr(T[52], T[59], c9a);
   assign {c11a, clr[10], dat[10]} = fr(T[53], T[60], c10a);

   generate
      for (i = 0; i < 11; i = i + 1) begin : sr
         always @(posedge clk)
            if (clr[i]) sq[i] <= 1'b0;
            else        sq[i] <= dat[i];
      end
   endgenerate

   reg p0b, p1b, c8aq, c8bq, c11aq, t61, t62;
   reg [7:4] Anq, Bq;
   always @(posedge clk) begin
      p0b   <= p0a;
      p1b   <= T[8];
      c8aq  <= c8a;
      c8bq  <= c8b;
      c11aq <= c11a;
      t61   <= T[61];
      t62   <= T[62];
      Anq   <= An[7:4];
      Bq    <= B[7:4];
   end

   // Final stage: high columns
   wire n8, c8c, z8, g4, c9b, u9b, c9c, c10b, z10, g5, c11b, c12, z12, g6, c13;

   assign p[0]   = p0b;
   assign p[1]   = p1b;
   assign p[7:2] = sq[5:0];

   assign n8  = ~(sq[6] & sq[7]);
   assign c8c = ~n8;
   assign z8  = ~(~(sq[6] | sq[7]) | c8c);
   assign {g4, p[8]} = dg(Anq[4], Bq[4], z8);

   assign {c9b, u9b}  = fa(sq[8], c8aq, c8bq);
   assign {c9c, p[9]} = fa(u9b, c8c, g4);

   assign {c10b, z10} = fa(sq[9], c9b, c9c);
   assign {g5, p[10]} = dg(Anq[5], Bq[5], z10);

   assign {c11b, p[11]} = fa(sq[10], c10b, g5);

   assign {c12, z12}  = fa(t61, c11aq, c11b);
   assign {g6, p[12]} = dg(Anq[6], Bq[6], z12);

   assign {c13, p[13]} = fa(t62, c12, g6);

   assign {p[15], p[14]} = dg(Anq[7], Bq[7], c13);

endmodule
