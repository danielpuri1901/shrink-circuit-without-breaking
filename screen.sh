#!/usr/bin/env bash
# Screen every RTLLM module: does the reference pass its own testbench, and how many cells has it?
# usage: screen.sh <rtllm checkout>
set -u
cd "$(dirname "$0")"; . ./prep.sh
echo "module,compiles,passes,cells,flops,last_line"
find "$1"/{Arithmetic,Control,Memory,Miscellaneous} -name testbench.v | sort | while read -r tb; do
  dir=$(dirname "$tb"); m=$(basename "$dir"); w=$(mktemp -d)
  cp "$dir"/* "$w"/
  rename_reference "$dir"/verified*.v > "$w/design.v"
  fix_testbench "$tb" > "$w/testbench.v"
  compiles=0 passes=0
  if (cd "$w" && iverilog -g2012 -o sim design.v testbench.v > log 2>&1); then
    compiles=1
    (cd "$w" && timeout 60 vvp -n sim > log 2>&1)
    grep -q "Your Design Passed" "$w/log" && passes=1
  fi
  last=$(tail -1 "$w/log" | tr -d '\r' | tr ',"' '; ')
  (cd "$w" && timeout 300 yosys -q -l synth.log -p "read_verilog -sv design.v; synth -flatten -auto-top; abc -g cmos2; tee -o stat.txt stat" > /dev/null 2>&1)
  cells=$(awk '/Number of cells:/{print $NF}' "$w/stat.txt" 2>/dev/null | tail -1)
  flops=$(awk '/DFF|DLATCH/{n+=$NF} END{print n+0}' "$w/stat.txt" 2>/dev/null)
  echo "$m,$compiles,$passes,${cells:-fail},${flops:-0},\"$last\""
done
