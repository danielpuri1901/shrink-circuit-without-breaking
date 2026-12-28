#!/usr/bin/env bash
# The visible part: is the submission valid, does it pass the testbench, how many cells has it?
# usage: judge.sh <module> <submission.v> <outdir>
# writes <outdir>/design.v (submission without comments), <outdir>/verdict (valid= passes= cells=) and logs
set -u
cd "$(dirname "$0")"; . ./prep.sh
m=$1; out=$(mkdir -p "$3" && cd "$3" && pwd); w=$(mktemp -d); prep "$m" "$w"

# Comments go first: tools obey some of them, for example "synopsys translate_off".
perl -0pe 's{("(?:\\.|[^"\\])*")|//[^\n]*|/\*.*?\*/}{defined $1 ? $1 : " "}ges' "$2" > "$out/design.v"

# Not valid: anything that can talk to the testbench or make synthesis see other code than simulation.
why=""
body=$(perl -0pe 's/`timescale[^\n]*//g' "$out/design.v")
grep -qP '\$(?!signed\b|unsigned\b|clog2\b)[A-Za-z_]' <<<"$body" && why="system task"
grep -q '`' <<<"$body" && why="compiler directive"
grep -qP '\\|"' <<<"$body" && why="string or escaped name"
grep -qP '\(\*(?!\s*\))' <<<"$body" && why="attribute"
grep -qwP 'initial|force|defparam|bind' <<<"$body" && why="initial, force, defparam or bind"
grep -qP '^\s*(reg|logic|integer)\b[^;=]*=' <<<"$body" && why="register with a start value"
grep -qP '[A-Za-z0-9_\]]\s*\.\s*[A-Za-z_]' <<<"$body" && why="hierarchical name"
if [ -n "$why" ]; then
  echo "valid=0 passes=0 cells=0" > "$out/verdict"; echo "not valid: $why" > "$out/log"; exit 0
fi

cp "$out/design.v" "$w/design.v"
passes=0
if (cd "$w" && iverilog -g2012 -o sim design.v testbench.v > "$out/log" 2>&1); then
  (cd "$w" && timeout 60 vvp -n sim > "$out/log" 2>&1) || echo "timeout or crash" >> "$out/log"
  grep -q "Your Design Passed" "$out/log" && ! grep -qE "Failed|failed|failures|Error|Timeout|timeout or crash" "$out/log" && passes=1
fi
(cd "$w" && timeout 300 yosys -q -l synth.log -p "read_verilog -sv design.v; hierarchy -check -top $m; synth -flatten -top $m; abc -g cmos2; tee -o stat.txt stat; write_verilog -noattr netlist.v" >/dev/null 2>&1)
cells=$(awk '/Number of cells:/{print $NF}' "$w/stat.txt" 2>/dev/null | tail -1)
[ -f "$w/netlist.v" ] && cp "$w/netlist.v" "$out/netlist.v"
grep -E "^ERROR" "$w/synth.log" >> "$out/log" 2>/dev/null
echo "valid=1 passes=$passes cells=${cells:-0}" > "$out/verdict"
