#!/usr/bin/env bash
# trace.sh RUN TURN MODULE [netlist]: show the signals of the contract around the first difference (Icarus, seed 1)
set -u; . ./prep.sh; m=$3; mkdir -p t; 
rename_reference third_party/rtllm/$m/verified*.v > t/o.v; script=""
for n in $(grep -oE '^[[:space:]]*module[[:space:]]+[A-Za-z_0-9]+' t/o.v | awk '{print $2}'); do script="$script -e s/\\b$n\\b/ref_$n/g"; done
sed $script t/o.v > t/ref.v; cp runs/$1/submissions/turn$2/$m.v t/d.v
[ "${4:-}" = netlist ] && yosys -q -p "read_verilog -sv t/d.v; hierarchy -check -top $m; synth -flatten -top $m; abc -g cmos2; write_verilog -noattr t/n.v" && cp t/n.v t/d.v
case $m in
  asyn_fifo) sig='full %b %b empty %b %b data %h %h winc %b rinc %b", p.rf, p.df, p.re, p.de, p.rd, p.dd, p.winc, p.rinc' ;;
  LIFObuffer) sig='en %b rw %b EMPTY %b %b FULL %b %b out %h %h", p.en, p.rw, p.re, p.de, p.rf, p.df, p.ro, p.do_' ;;
  RAM) sig='we %b wa %d wd %h re %b ra %d out %h %h", p.we, p.wa, p.wd, p.re, p.ra, p.ro, p.do_' ;;
  calendar) sig='%d:%d:%d and %d:%d:%d", p.rh, p.rm, p.rs, p.dh, p.dm, p.ds' ;;
  fixed_*) sig='a %h b %h c %h %h", p.a, p.b, p.rc, p.dc' ;;
esac
show="if (i >= from) \$display(\"step %0d clk %b%b rst %b bad %b | $sig"
sed "s/    #2 if (!boot/    #2 $show, i, clk, clk_b, rst, bad); if (!boot/" referee/harness.sv | sed 's/display("step %0d clk %b%b rst %b bad %b | \(.*\)", p\.\(.*\), i, clk, clk_b, rst, bad);/display("step %0d clk %b%b rst %b bad %b | \1", i, clk, clk_b, rst, bad, p.\2);/; s/  integer seed, /  integer from = FROM, seed, /' > t/h0.sv
sed 's/FROM/1000000000/' t/h0.sv > t/h.sv
iverilog -g2012 -Ireferee -s harness -o t/a.vvp t/ref.v t/d.v referee/$m.sv t/h.sv && s=$(vvp -n t/a.vvp +seed=1 | grep -oE 'step [0-9]+$' | grep -oE '[0-9]+')
echo "== $1 turn $2 $m ${4:-rtl}: first difference at step $s"; [ -n "$s" ] || exit 0
sed "s/FROM/$((s - 2))/" t/h0.sv > t/h.sv; iverilog -g2012 -Ireferee -s harness -o t/a.vvp t/ref.v t/d.v referee/$m.sv t/h.sv && vvp -n t/a.vvp +seed=1 | tail -${TAIL:-9}
