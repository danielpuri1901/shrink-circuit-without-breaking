// asyn_fifo. Two clocks: clk writes, clk_b reads. Both resets asynchronous, active low.
// wfull and rempty always matter. rdata matters once a word was read since the last reset.
`include "diff.svh"
`ifndef WIDTH
  `define WIDTH 8
  `define DEPTH 16
`else
  `define SIZED #(.WIDTH(`WIDTH), .DEPTH(`DEPTH))
`endif
`ifndef SIZED
  `define SIZED
`endif
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 40000, RESET_ONE_IN = 300, CLOCKS = 2;
  // Writes and reads are biased in long phases, so that the FIFO gets full and empty.
  reg [7:0] phase = 0;
  always @(posedge clk) phase <= phase + 1;
  wire winc = phase[6] ? stim[0] | stim[1] : stim[0] & stim[1];
  wire rinc = phase[6] ? stim[2] & stim[3] : stim[2] | stim[3];
  wire [`WIDTH-1:0] wdata = stim[4 +: `WIDTH];
  wire [`WIDTH-1:0] rd, dd;
  wire rf, re, df, de;
  ref_asyn_fifo `SIZED r(.wclk(clk), .rclk(clk_b), .wrstn(!rst), .rrstn(!rst), .winc(winc),
    .rinc(rinc), .wdata(wdata), .wfull(rf), .rempty(re), .rdata(rd));
  asyn_fifo `SIZED d(.wclk(clk), .rclk(clk_b), .wrstn(!rst), .rrstn(!rst), .winc(winc),
    .rinc(rinc), .wdata(wdata), .wfull(df), .rempty(de), .rdata(dd));
  reg has_read = 0;
  always @(posedge clk_b or posedge rst)
    if (rst) has_read <= 0; else if (rinc && !re) has_read <= 1;
  assign bad = `DIFF(rf, df) || `DIFF(re, de) || (has_read && `DIFF(rd, dd));
endmodule
