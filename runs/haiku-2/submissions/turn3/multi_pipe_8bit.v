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

   // valid pipeline
   reg [2:0] mul_en_out_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_en_out_reg <= 3'd0;
         mul_en_out     <= 1'b0;
      end
      else begin
         mul_en_out_reg <= {mul_en_out_reg[1:0], mul_en_in};
         mul_en_out     <= mul_en_out_reg[2];
      end

   // input stage: gating mul_a alone zeroes the product when mul_en_in is low
   reg [7:0] mul_a_reg;
   reg [7:0] mul_b_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_a_reg <= 8'd0;
         mul_b_reg <= 8'd0;
      end
      else begin
         mul_a_reg <= mul_en_in ? mul_a : 8'd0;
         mul_b_reg <= mul_b;
      end

   // partial product rows
   wire [7:0] p0 = {8{mul_b_reg[0]}} & mul_a_reg;
   wire [7:0] p1 = {8{mul_b_reg[1]}} & mul_a_reg;
   wire [7:0] p2 = {8{mul_b_reg[2]}} & mul_a_reg;
   wire [7:0] p3 = {8{mul_b_reg[3]}} & mul_a_reg;
   wire [7:0] p4 = {8{mul_b_reg[4]}} & mul_a_reg;
   wire [7:0] p5 = {8{mul_b_reg[5]}} & mul_a_reg;
   wire [7:0] p6 = {8{mul_b_reg[6]}} & mul_a_reg;
   wire [7:0] p7 = {8{mul_b_reg[7]}} & mul_a_reg;

   // carry-save array: row k adds p_k into the running sum
   wire [7:0] c0 = 8'd0;
   wire [7:0] s0 = p0;

   wire [7:0] y1 = {1'b0, s0[7:1]};
   wire [7:0] s1 = p1 ^ y1 ^ c0;
   wire [7:0] c1 = (p1 & y1) | (p1 & c0) | (y1 & c0);

   wire [7:0] y2 = {1'b0, s1[7:1]};
   wire [7:0] s2 = p2 ^ y2 ^ c1;
   wire [7:0] c2 = (p2 & y2) | (p2 & c1) | (y2 & c1);

   wire [7:0] y3 = {1'b0, s2[7:1]};
   wire [7:0] s3 = p3 ^ y3 ^ c2;
   wire [7:0] c3 = (p3 & y3) | (p3 & c2) | (y3 & c2);

   wire [7:0] y4 = {1'b0, s3[7:1]};
   wire [7:0] s4 = p4 ^ y4 ^ c3;
   wire [7:0] c4 = (p4 & y4) | (p4 & c3) | (y4 & c3);

   wire [7:0] y5 = {1'b0, s4[7:1]};
   wire [7:0] s5 = p5 ^ y5 ^ c4;
   wire [7:0] c5 = (p5 & y5) | (p5 & c4) | (y5 & c4);

   wire [7:0] y6 = {1'b0, s5[7:1]};
   wire [7:0] s6 = p6 ^ y6 ^ c5;
   wire [7:0] c6 = (p6 & y6) | (p6 & c5) | (y6 & c5);

   wire [7:0] y7 = {1'b0, s6[7:1]};
   wire [7:0] s7 = p7 ^ y7 ^ c6;
   wire [7:0] c7 = (p7 & y7) | (p7 & c6) | (y7 & c6);

   // final carry-propagate adder for the upper byte
   wire [7:0] v1 = {1'b0, s7[7:1]};
   wire [7:0] v2 = c7;
   wire [7:0] hi;
   wire [8:0] fc;

   assign fc[0] = 1'b0;

   genvar k;
   generate
      for (k = 0; k < 8; k = k + 1) begin : g_fin
         assign hi[k]   = v1[k] ^ v2[k] ^ fc[k];
         assign fc[k+1] = (v1[k] & v2[k]) | (v1[k] & fc[k]) | (v2[k] & fc[k]);
      end
   endgenerate

   wire [15:0] prod = {hi, s7[0], s6[0], s5[0], s4[0], s3[0], s2[0], s1[0], s0[0]};

   // output pipeline
   reg [15:0] mul_prod_reg;
   reg [15:0] mul_out_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_prod_reg <= 16'd0;
         mul_out_reg  <= 16'd0;
         mul_out      <= 16'd0;
      end
      else begin
         mul_prod_reg <= prod;
         mul_out_reg  <= mul_prod_reg;
         mul_out      <= mul_out_reg;
      end

endmodule
