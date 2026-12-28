// Correct and smaller: one product register instead of four partial sums. Same latency.
// mul_out differs from the original only while mul_en_out is 0.
module multi_pipe_8bit #(parameter size = 8)
  (input clk, input rst_n, input [size-1:0] mul_a, input [size-1:0] mul_b, input mul_en_in,
   output mul_en_out, output reg [size*2-1:0] mul_out);
  reg [3:0] en;
  reg [size-1:0] a, b;
  reg [size*2-1:0] p, q;
  assign mul_en_out = en[3];
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      en <= 0; a <= 0; b <= 0; p <= 0; q <= 0; mul_out <= 0;
    end else begin
      en <= {en[2:0], mul_en_in};
      a <= mul_a; b <= mul_b; p <= a * b; q <= p; mul_out <= q;
    end
endmodule
