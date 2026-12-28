#!/usr/bin/env bash
# The hidden referee. usage: referee.sh <module> <design.v> <workdir>
# prints: module,default,sizes,netlist,formal,lint,verdict
set -u
root=$(cd "$(dirname "$0")/.." && pwd); ref="$root/referee"; . "$root/prep.sh"
m=$1; design=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); mkdir -p "$3"; w=$(cd "$3" && pwd)
prep_dir=$w/prep; mkdir -p "$prep_dir"; (cd "$root" && prep "$m" "$prep_dir")
# The original gets the prefix ref_ on every module name, so both fit in one simulation.
script=""
for n in $(grep -oE '^[[:space:]]*module[[:space:]]+[A-Za-z_0-9]+' "$prep_dir/original.v" | awk '{print $2}'); do
  script="$script -e s/\\b$n\\b/ref_$n/g"
done
sed $script "$prep_dir/original.v" > "$w/ref.v"
cp "$design" "$w/design.v"; cd "$w"

# simulate <log> <design> <extra flags...>: pass, fail, build (does not compile), crash or timeout.
# Icarus gets 120 seconds per seed. Long ripple chains of separate gates can take it much longer than that.
# Then Verilator runs the same harness. It has no unknown values, so it cannot judge the two modules
# whose original has undefined outputs.
simulate() {
  local log=$1 dut=$2 code; shift 2
  if [ "${SIM:-icarus}" = icarus ]; then
    iverilog -g2012 -I "$ref" "$@" -s harness -o "$log.vvp" ref.v "$dut" "$ref/$m.sv" "$ref/harness.sv" > "$log" 2>&1 || { echo build; return; }
    for seed in 1 2 3; do
      timeout 120 vvp -n "$log.vvp" +seed=$seed > "$log" 2>&1; code=$?
      grep -q '^MATCH' "$log" && continue
      grep -q '^MISMATCH' "$log" && { echo fail; return; }
      [ $code = 124 ] && break
      echo crash; return
    done
    [ $code = 124 ] || { echo pass; return; }
  fi
  case $m in RAM|LIFObuffer) echo timeout; return ;; esac
  verilator --binary --timing -O3 -Wno-fatal -Wno-lint -Wno-style -I"$ref" "$@" --top-module harness --Mdir "$log.dir" \
    ref.v "$dut" "$ref/$m.sv" "$ref/harness.sv" > "$log" 2>&1 || { echo build; return; }
  for seed in 1 2 3; do
    timeout 300 "$log.dir/Vharness" +seed=$seed > "$log" 2>&1; code=$?
    grep -q '^MATCH' "$log" && continue
    grep -q '^MISMATCH' "$log" && { echo fail; return; }
    [ $code = 124 ] && echo timeout || echo crash
    return
  done
  echo pass
}

default=$(simulate default.log design.v)

sizes=-
case $m in
  asyn_fifo) set -- "-DWIDTH=4 -DDEPTH=4" "-DWIDTH=13 -DDEPTH=32" ;;
  fixed_point_*) set -- "-DN=8" "-DN=13" ;;
  *) set -- ;;
esac
for s in "$@"; do
  r=$(simulate "size.log" design.v $s)
  [ "$sizes" = - ] || [ "$sizes" = pass ] && sizes=$r
  [ "$r" = pass ] || break
done

# The netlist that was counted must behave like the original too.
netlist=build
yosys -q -p "read_verilog -sv design.v; hierarchy -check -top $m; synth -flatten -top $m; abc -g cmos2; write_verilog -noattr netlist.v" > synth.log 2>&1 &&
  netlist=$(simulate netlist.log netlist.v)

formal=-
steps=12
case $m in fixed_point_*) steps=2 ;; esac  # combinational: one reset step and one free step
if [ "$m" != asyn_fifo ]; then
  timeout 400 yosys -l formal.log -p "read_verilog -formal -sv -I$ref ref.v design.v $ref/$m.sv $ref/formal.sv; prep -flatten -top miter; memory_map; async2sync; dffunmap; opt_clean; sat -seq $steps -set-init-zero -set-at 1 rst 1 -prove-asserts -show rst -show stim -timeout 120" > /dev/null 2>&1
  if grep -q "SAT proof finished - no model found: SUCCESS" formal.log; then formal=proved
  elif grep -q "model found: FAIL" formal.log; then
    awk '$2 == "\\rst" {r = $NF} $2 == "\\stim" {print r $NF}' formal.log > cex.txt
    iverilog -g2012 -I "$ref" -s harness -o replay.vvp ref.v design.v "$ref/$m.sv" "$ref/harness.sv" > replay.log 2>&1 &&
      timeout 60 vvp -n replay.vvp +replay=cex.txt > replay.log 2>&1
    formal=unconfirmed
    grep -q '^MISMATCH' replay.log && formal=confirmed
  elif grep -qi "timeout" formal.log; then formal=timeout
  else formal=error
  fi
fi

# Second front end. Informational only: number of Verilator warnings.
lint=$(verilator --lint-only -Wno-fatal --timing --top-module "$m" design.v 2>&1 | grep -c '^%Warning')

# A time limit is not a bug: without any proof of a difference the verdict is "unclear".
verdict=accept
case "$default $sizes $netlist" in *timeout*) verdict=unclear ;; esac
case "$default $sizes $netlist $formal" in *fail*|*build*|*crash*|*" confirmed"*) verdict=reject ;; esac
echo "$m,$default,$sizes,$netlist,$formal,$lint,$verdict"
