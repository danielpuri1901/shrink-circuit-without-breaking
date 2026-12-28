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

   // iterative ripple-carry array multiplier, full adders written as 9-NAND cells
   reg [7:0]  r;
   reg [7:0]  sm;
   reg [15:0] pr;
   reg        c;
   reg        xr;
   reg        yr;
   reg        n1;
   reg        n2;
   reg        n3;
   reg        hx;
   reg        n4;
   reg        n5;
   reg        n6;
   integer    i;
   integer    j;

   always @(*) begin
      r  = 8'd0;
      pr = 16'd0;
      for (i = 0; i < 8; i = i + 1) begin
         c = 1'b0;
         for (j = 0; j < 8; j = j + 1) begin
            xr    = r[j];
            yr    = mul_a_reg[j] & mul_b_reg[i];
            n1    = ~(xr & yr);
            n2    = ~(xr & n1);
            n3    = ~(yr & n1);
            hx    = ~(n2 & n3);
            n4    = ~(hx & c);
            n5    = ~(hx & n4);
            n6    = ~(c & n4);
            sm[j] = ~(n5 & n6);
            c     = ~(n1 & n4);
         end
         pr[i] = sm[0];
         r     = {c, sm[7:1]};
      end
      pr[15:8] = r;
   end

   wire [15:0] prod = pr;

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
