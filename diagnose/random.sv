module top;
  integer seed = 1, i;
  initial begin
    for (i = 0; i < 40; i = i + 1) $write("%h ", $random(seed));
    $display(""); $finish;
  end
endmodule
