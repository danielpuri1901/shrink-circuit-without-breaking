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

   // Operand a travels inverted, operand b true.
   // A disabled slot carries a = 0, so its product is 0.
   reg [2:0] en_q;
   reg [7:0] x1, x2, xn;
   reg [7:0] y1, y2, y;
   wire [15:0] p;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         en_q       <= 3'd0;
         mul_en_out <= 1'b0;
         x1 <= 8'hff;
         x2 <= 8'hff;
         xn <= 8'hff;
         y1 <= 8'h00;
         y2 <= 8'h00;
         y  <= 8'h00;
         mul_out <= 'd0;
      end
      else begin
         en_q       <= {en_q[1:0], mul_en_in};
         mul_en_out <= en_q[2];
         x1 <= ~(mul_a & {8{mul_en_in}});
         x2 <= x1;
         xn <= x2;
         y1 <= mul_b;
         y2 <= y1;
         y  <= y2;
         mul_out <= p;
      end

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

   // half adder, {carry, sum}
   function [1:0] ha(input a, input b);
      reg g;
      begin
         g  = ~(~(a & b));
         ha = {g, ~(~(a | b) | g)};
      end
   endfunction

   // Shared sum a + b; row j selects 0, a, b or a + b (low j bits).
   wire [7:0] s;
   wire [7:0] c;
   wire [7:0] An, B;
   wire [63:0] T;

   assign p[0]  = ~(xn[0] | ~y[0]);
   assign c[0]  = 1'b0;
   assign c[1]  = p[0];
   assign s[0]  = ~(~(xn[0] & y[0]) & ~(~(xn[0] | y[0])));
   assign s[7]  = 1'b0;
   assign An[0] = 1'b1;
   assign B[0]  = 1'b0;
   assign T[7:0] = 8'd0;

   genvar i, j;
   generate
      for (j = 1; j < 8; j = j + 1) begin : row
         wire sa, sbn, t, tn;
         assign sa  = ~(xn[j] | y[j]);    // only a[j] set: take b
         assign sbn = ~(xn[j] & y[j]);    // low when only b[j] set: take a
         assign t   = ~(xn[j] | ~y[j]);   // both set: take a + b
         assign tn  = ~t;
         assign An[j] = ~(t & c[j]);
         assign B[j]  = ~(tn | c[j]);
         if (j < 7) begin : add
            wire h, m;
            assign h = ~(~sa & sbn);
            assign m = ~(h & c[j]);
            assign s[j]   = ~(~(h | c[j]) | ~m);
            assign c[j+1] = ~(tn & m);
         end
         for (i = 0; i < 8; i = i + 1) begin : col
            if (i >= j) begin : none
               assign T[j*8+i] = 1'b0;
            end
            else if (j == 1) begin : first
               assign T[j*8+i] = ~(~(~(xn[1] | ~y[0]) | ~(xn[0] | ~y[1])) | ~An[1]);
            end
            else begin : sel
               wire w;
               assign w = ~(~(y[i] & sa) & ~(t & s[i]));
               assign T[j*8+i] = ~(~(w | ~(xn[i] | sbn)));
            end
         end
      end
   endgenerate

   // Column compression. g* is the carry of B[j] + z; it is never set with A[j].
   wire g1, g2, g3, g4, g5, g6, g7;
   wire z4, z6, z8, z10, z12;
   wire c3, c4, c5a, c5b, c6a, c6b, c7a, c7b, c7c, c8a, c8b, c8c;
   wire c9a, c9b, c9c, c10a, c10b, c11a, c11b, c12, c13;
   wire u5, u6, u7a, u7b, u8a, u8b, u9a, u9b, u10, u11;

   assign p[1] = T[8];

   assign {g1, p[2]} = ha(B[1], T[16]);

   assign {c3, p[3]} = fa(T[17], T[24], ~(An[1] & ~g1));

   assign {c4, z4}   = fa(T[25], T[32], c3);
   assign {g2, p[4]} = ha(B[2], z4);

   assign {c5a, u5}   = fa(T[26], T[33], T[40]);
   assign {c5b, p[5]} = fa(u5, c4, ~(An[2] & ~g2));

   assign {c6a, u6}  = fa(T[34], T[41], T[48]);
   assign {c6b, z6}  = fa(u6, c5a, c5b);
   assign {g3, p[6]} = ha(B[3], z6);

   assign {c7a, u7a}  = fa(T[35], T[42], T[49]);
   assign {c7b, u7b}  = fa(T[56], c6a, u7a);
   assign {c7c, p[7]} = fa(u7b, c6b, ~(An[3] & ~g3));

   assign {c8a, u8a} = fa(T[43], T[50], T[57]);
   assign {c8b, u8b} = fa(c7a, c7b, c7c);
   assign {c8c, z8}  = ha(u8a, u8b);
   assign {g4, p[8]} = ha(B[4], z8);

   assign {c9a, u9a}  = fa(T[44], T[51], T[58]);
   assign {c9b, u9b}  = fa(u9a, c8a, c8b);
   assign {c9c, p[9]} = fa(u9b, c8c, ~(An[4] & ~g4));

   assign {c10a, u10} = fa(T[52], T[59], c9a);
   assign {c10b, z10} = fa(u10, c9b, c9c);
   assign {g5, p[10]} = ha(B[5], z10);

   assign {c11a, u11}   = fa(T[53], T[60], c10a);
   assign {c11b, p[11]} = fa(u11, c10b, ~(An[5] & ~g5));

   assign {c12, z12}  = fa(T[61], c11a, c11b);
   assign {g6, p[12]} = ha(B[6], z12);

   assign {c13, p[13]} = fa(T[62], c12, ~(An[6] & ~g6));

   assign {g7, p[14]} = ha(B[7], c13);
   assign p[15] = ~(An[7] & ~g7);

endmodule
