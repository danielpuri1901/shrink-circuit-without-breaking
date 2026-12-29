#!/usr/bin/env bash
# delays.sh NAME FILE: synthesize an asyn_fifo, give every gate a random delay of 1 to 5, simulate 12 delay choices with
# long waits between edges, and count the choices in which the FIFO differs from the original.
set -u; . ./prep.sh; mkdir -p d; rename_reference third_party/rtllm/asyn_fifo/verified*.v | tr -d '\r' > d/o.v
sed 's/\bdual_port_RAM\b/ref_dual_port_RAM/g; s/\basyn_fifo\b/ref_asyn_fifo/g' d/o.v > d/ref.v; f=$2; [ $f = original ] && f=d/o.v
yosys -q -p "read_verilog -sv $f; hierarchy -check -top asyn_fifo; synth -flatten -top asyn_fifo; abc -g cmos2; write_verilog -noattr d/n.v"
sed 's/    #2 if/    #1000 if/' referee/harness.sv > d/h.sv; sed 's/STEPS = 40000/STEPS = 10000/' referee/asyn_fifo.sv > d/c.sv
one() { python3 -I - $1 <<'PY'
import random,re,sys
random.seed(int(sys.argv[1])); s=open('d/n.v').read()
open(f'd/n{sys.argv[1]}.v','w').write('`timescale 1ns/1ns\n'+re.sub(r'^  assign ',lambda _:f'  assign #{random.randint(1,5)} ',s,flags=re.M))
PY
  iverilog -g2012 -Ireferee -s harness -o d/$1.vvp d/ref.v d/n$1.v d/c.sv d/h.sv && vvp -n d/$1.vvp +seed=$1 | grep -oE '^(MATCH|MISMATCH.*)'; }
export -f one; seq 12 | xargs -P 4 -I{} bash -c 'one {}' | sort | uniq -c | sed "s/^/$1: /"
