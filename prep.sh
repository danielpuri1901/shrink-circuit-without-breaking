# Every change made to a copy of the RTLLM files. Source this file.
MODULES="LIFObuffer RAM adder_pipe_64bit asyn_fifo calendar fixed_point_adder fixed_point_subtractor multi_pipe_4bit multi_pipe_8bit traffic_light"

# Reference module names must match what the testbench instantiates.
rename_reference() {
  perl -pe 's/\bverified_//g; s/\badder_64bit\b/adder_pipe_64bit/g; s/\bmulti_pipe\b/multi_pipe_4bit/g' "$@"
}

# Icarus has no `break`. `disable` of a named block around the loop does the same.
# It is the only change to a testbench.
fix_testbench() {
  awk '/repeat \(17\) begin/ { sub(/repeat/, "begin : fill repeat"); inloop = 1 }
       inloop && /^  end\r?$/ { sub(/end/, "end end"); inloop = 0 }
       { sub(/ break;/, " disable fill;") } 1' "$@"
}

# prep <module> <dir>: reference design, testbench and data files
prep() {
  cp third_party/rtllm/"$1"/* "$2"/
  rename_reference third_party/rtllm/"$1"/verified*.v > "$2"/original.v
  fix_testbench third_party/rtllm/"$1"/testbench.v > "$2"/testbench.v
}
