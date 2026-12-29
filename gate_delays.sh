#!/usr/bin/env bash
# Added after the first judgement, and not part of any verdict. The referee simulates without gate delays.
# This test gives every gate and every flip-flop of the synthesized circuit a random delay of 1 to 5 units, waits long
# enough between clock edges, and compares with the original. It repeats that for 12 choices of delays.
# usage: gate_delays.sh MODULE   prints: circuit, module, choices that match, choices that differ
set -u
cd "$(dirname "$0")"; . ./prep.sh; export m=$1; export d=$(mktemp -d)
rename_reference third_party/rtllm/$m/verified*.v | tr -d '\r' > "$d/original.v"
script=""
for n in $(grep -oE '^[[:space:]]*module[[:space:]]+[A-Za-z_0-9]+' "$d/original.v" | awk '{print $2}'); do script="$script -e s/\\b$n\\b/ref_$n/g"; done
sed $script "$d/original.v" > "$d/ref.v"
sed 's/    #2 if/    #2000 if/' referee/harness.sv > "$d/harness.sv"
sed -E 's/STEPS = [0-9]+/STEPS = 2000/' "referee/$m.sv" > "$d/contract.sv"
one() { # <netlist> <choice>
  local n=$d/$(basename "$1" .net)-$2
  python3 -I - "$1" "$2" > "$n.v" <<'PY'
import random, re, sys
random.seed(int(sys.argv[2])); wait = lambda: f"#{random.randint(1, 5)} "
s = open(sys.argv[1]).read()
s = re.sub(r"^(  assign )", lambda x: x[1] + wait(), s, flags=re.M)
print("`timescale 1ns/1ns\n" + re.sub(r"(<= )", lambda x: x[1] + wait(), s))
PY
  iverilog -g2012 -Ireferee -s harness -o "$n.vvp" "$d/ref.v" "$n.v" "$d/contract.sv" "$d/harness.sv" && timeout 100 vvp -n "$n.vvp" +seed=$2 | grep -oE '^(MATCH|MISMATCH)' || echo NONE
}
export -f one
check() { # <name> <file>
  yosys -q -p "read_verilog -sv $2; hierarchy -check -top $m; synth -flatten -top $m; abc -g cmos2; write_verilog -noattr $d/$1.net" || return
  local r; r=$(seq 12 | xargs -P 4 -I{} bash -c "one $d/$1.net {}")
  echo "$1,$m,$(grep -c '^MATCH' <<<"$r"),$(grep -c '^MISMATCH' <<<"$r")"
}
check original "$d/original.v"
for run in opus-1 opus-2 opus-3 haiku-1 haiku-2 haiku-3; do
  last=$(python3 agent.py accepted $run | grep " $m\$" | tail -1 | cut -d' ' -f1)
  for t in $(python3 agent.py accepted $run | grep " $m\$" | cut -d' ' -f1); do
    # the last accepted circuit of the run, and every accepted one that makes a clock out of logic
    f=runs/$run/submissions/turn$t/$m.v
    if [ "$t" = "$last" ] || sed 's#//.*##' "$f" | grep -oE '(pos|neg)edge +[A-Za-z_0-9]+' | grep -qvE ' (w?clk|rclk|CLK|Clk|wrstn|rrstn|rst_n|RST)$'; then
      check "$run-turn$t" "$f"
    fi
  done
done
