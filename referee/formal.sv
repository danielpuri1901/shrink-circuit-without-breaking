// Bounded formal check of one contract: from reset, no input sequence of the given length
// makes `bad` true. The same `pair` module is used by the simulator.
module miter(input clk, input rst, input [159:0] stim);
  reg booted = 0;
  always @(posedge clk) booted <= 1;
  wire bad;
  pair p(.clk(clk), .clk_b(clk), .rst(rst), .boot(!booted), .stim(stim), .bad(bad));
  always @* if (booted) assert (!bad);
endmodule
