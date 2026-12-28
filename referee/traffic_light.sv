// traffic_light. Reset asynchronous, active low. All four outputs always matter.
`include "diff.svh"
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 100000, RESET_ONE_IN = 800, CLOCKS = 1;
  wire ask = &stim[3:0];
  wire [7:0] rc, dc;
  wire rr, ry, rg, dr, dy, dg;
  ref_traffic_light r(.rst_n(!rst), .clk(clk), .pass_request(ask), .clock(rc), .red(rr), .yellow(ry), .green(rg));
  traffic_light d(.rst_n(!rst), .clk(clk), .pass_request(ask), .clock(dc), .red(dr), .yellow(dy), .green(dg));
  assign bad = `DIFF(rc, dc) || `DIFF({rr, ry, rg}, {dr, dy, dg});
endmodule
