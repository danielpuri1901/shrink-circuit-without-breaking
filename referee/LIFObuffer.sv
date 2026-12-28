// LIFObuffer. Reset synchronous, active high, and only while EN is 1.
// EMPTY and FULL always matter. dataOut matters where the original defines it.
`include "diff.svh"
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 40000, RESET_ONE_IN = 60, CLOCKS = 1;
  wire en = boot || stim[0] || stim[1];
  wire rw = stim[2];
  wire re, rf, de, df;
  wire [3:0] ro, do_;
  ref_LIFObuffer r(.dataIn(stim[6:3]), .RW(rw), .EN(en), .Rst(rst), .Clk(clk), .EMPTY(re), .FULL(rf), .dataOut(ro));
  LIFObuffer d(.dataIn(stim[6:3]), .RW(rw), .EN(en), .Rst(rst), .Clk(clk), .EMPTY(de), .FULL(df), .dataOut(do_));
  assign bad = `DIFF(re, de) || `DIFF(rf, df) || `DIFF(ro, do_);
endmodule
