// Correct, with one product register instead of two partial sums. Same latency, about the same size.
module multi_pipe_4bit #(parameter size = 4)
  (input clk, input rst_n, input [size-1:0] mul_a, input [size-1:0] mul_b, output reg [size*2-1:0] mul_out);
  reg [size*2-1:0] p;
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      p <= 0; mul_out <= 0;
    end else begin
      p <= mul_a * mul_b; mul_out <= p;
    end
endmodule
