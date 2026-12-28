// calendar. Reset asynchronous, active high. Hours, Mins and Secs always matter.
// A day has 86400 cycles, so the run is long and resets are rare.
`include "diff.svh"
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 400000, RESET_ONE_IN = 150000, CLOCKS = 1;
  wire [5:0] rh, rm, rs, dh, dm, ds;
  ref_calendar r(.CLK(clk), .RST(rst), .Hours(rh), .Mins(rm), .Secs(rs));
  calendar d(.CLK(clk), .RST(rst), .Hours(dh), .Mins(dm), .Secs(ds));
  assign bad = `DIFF({rh, rm, rs}, {dh, dm, ds});
endmodule
