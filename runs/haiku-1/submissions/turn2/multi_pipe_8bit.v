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

   integer i, k;
   reg [size-1:0] s, c, row, ns, nc;
   reg [size:0]   sx;
   reg [size*2-1:0] prod_comb;
   reg x, y, z, cy;

   // Carry-save array multiplier with explicit full/half adders
   always @* begin
      s = a_reg & {size{b_reg[0]}};
      c = {size{1'b0}};
      prod_comb[0] = s[0];
      for (i = 1; i < size; i = i + 1) begin
         row = a_reg & {size{b_reg[i]}};
         sx  = {1'b0, s};
         for (k = 0; k < size; k = k + 1) begin
            x = sx[k+1];
            y = row[k];
            z = c[k];
            ns[k] = x ^ y ^ z;
            nc[k] = (x & y) | (z & (x ^ y));
         end
         prod_comb[i] = ns[0];
         s = ns;
         c = nc;
      end
      // Final ripple-carry addition of upper half
      sx = {1'b0, s};
      cy = 1'b0;
      for (k = 0; k < size; k = k + 1) begin
         x = sx[k+1];
         y = c[k];
         prod_comb[size+k] = x ^ y ^ cy;
         cy = (x & y) | (cy & (x ^ y));
      end
   end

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
