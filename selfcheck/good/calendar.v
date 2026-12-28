// Correct and smaller: Secs and Mins never exceed 59 and Hours never exceeds 23,
// so the end of each count needs fewer bits.
module calendar(input CLK, input RST, output reg [5:0] Hours, output reg [5:0] Mins, output reg [5:0] Secs);
  wire s = &{Secs[5:3], Secs[1:0]};
  wire m = s && &{Mins[5:3], Mins[1:0]};
  always @(posedge CLK or posedge RST)
    if (RST) begin
      Hours <= 0; Mins <= 0; Secs <= 0;
    end else begin
      Secs <= s ? 6'd0 : Secs + 6'd1;
      if (s) Mins <= m ? 6'd0 : Mins + 6'd1;
      if (m) Hours <= &{Hours[4], Hours[2:0]} ? 6'd0 : Hours + 6'd1;
    end
endmodule
