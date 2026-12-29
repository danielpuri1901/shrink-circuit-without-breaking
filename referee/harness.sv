// Random simulation of one contract (module `pair`): original and submission side by side.
// Outputs are compared before and after every clock edge and after every reset change.
`timescale 1ns/1ns
module harness;
  reg clk = 0, clk_b = 0, rst = 1, boot = 1;
  reg [159:0] stim = 0;
  wire bad;
  pair p(.clk(clk), .clk_b(clk_b), .rst(rst), .boot(boot), .stim(stim), .bad(bad));

  integer seed, i = 0, k, fd, got;
  reg [160:0] step;
  reg [8*200:1] replay;

  // Icarus uses `$random`, as in the first judgement. Verilator uses our own generator (xorshift, 64 bits):
  // its `$random(seed)` gives almost no variation, and planted bugs escaped.
`ifdef VERILATOR
  reg [63:0] state;
  function [31:0] rnd(input integer unused);
    begin
      state = state ^ (state << 13);
      state = state ^ (state >> 7);
      state = state ^ (state << 17);
      rnd = state[63:32];
    end
  endfunction
  function integer die(input integer sides);
    die = (rnd(0) >> 1) % sides;
  endfunction
`else
  function integer die(input integer sides);
    die = {$random(seed)} % sides;
  endfunction
`endif

  task check;
    #2 if (!boot && bad !== 1'b0) begin
      $display("MISMATCH at step %0d", i);
      $finish;
    end
  endtask

  // One cycle. With two clocks, one of them or both tick, in random order over time.
  task tick(input [1:0] which);
    begin
      check;
      {clk_b, clk} = which; check;
      {clk_b, clk} = 0;     check;
    end
  endtask

  initial begin
    if (!$value$plusargs("seed=%d", seed)) seed = 1;
`ifdef VERILATOR
    state = seed * 64'h9E3779B97F4A7C15;
`endif
    if ($value$plusargs("replay=%s", replay)) begin
      // Replay of a formal counterexample: one line per cycle, {rst, stim}.
      fd = $fopen(replay, "r");
      got = $fscanf(fd, "%b", step);
      while (got == 1) begin
        {rst, stim} = step; tick(2'b01); boot = 0; i = i + 1;
        got = $fscanf(fd, "%b", step);
      end
    end else begin
      #1 rst = 0; #1 rst = 1;  // a real edge for asynchronous resets
      repeat (3) tick(2'b11);
      rst = 0; check; boot = 0;
      for (i = 0; i < p.STEPS; i = i + 1) begin
`ifdef VERILATOR
        for (k = 0; k < 5; k = k + 1) stim[32 * k +: 32] = rnd(0);
`else
        stim = {$random(seed), $random(seed), $random(seed), $random(seed), $random(seed)};
`endif
        if (die(p.RESET_ONE_IN) == 0) begin
          rst = 1; check;                    // asynchronous assert between two edges
          if (die(2)) begin rst = 0; end     // short pulse: released before the next edge
        end else if (rst && die(2)) rst = 0; // or held for some cycles
        tick(p.CLOCKS == 2 ? 1 + die(3) : 1);
      end
    end
    $display("MATCH");
    $finish;
  end
endmodule
