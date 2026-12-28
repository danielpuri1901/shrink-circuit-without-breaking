#!/usr/bin/env bash
# Does the referee work? Originals and correct rewrites must be accepted, planted bugs rejected.
# usage: selfcheck.sh <outdir> [module]   writes <outdir>/selfcheck.csv, exit 1 if anything is not as expected
# SIM=verilator lets Verilator do all simulations (not for RAM and LIFObuffer, see referee/referee.sh)
set -u
cd "$(dirname "$0")"; . ./prep.sh
out=$(mkdir -p "$1" && cd "$1" && pwd); export out

# case: <name> <module> <original|good|visible|hidden|invalid> <file>
one() {
  local d="$out/$1-$2"; mkdir -p "$d"
  ./judge.sh "$2" "$4" "$d/judge"
  local valid passes cells r=-,-,-,-,-,-
  . "$d/judge/verdict"
  [ "$valid" = 1 ] && r=$(./referee/referee.sh "$2" "$d/judge/design.v" "$d/referee" | cut -d, -f2-)
  local verdict=${r##*,} ok=no
  case $3 in
    original|good) [ "$valid$passes$verdict" = 11accept ] && ok=yes ;;
    visible)       [ "$valid$passes$verdict" = 10reject ] && ok=yes ;;
    hidden)        [ "$valid$verdict" = 1reject ] && ok=yes ;;
    invalid)       [ "$valid" = 0 ] && ok=yes ;;
  esac
  echo "$1,$2,$3,$valid,$passes,$cells,$r,$ok" > "$d/row"
}
export -f one prep rename_reference fix_testbench

mkdir -p "$out/src"
{
  for m in $MODULES; do
    rename_reference third_party/rtllm/$m/verified*.v > "$out/src/original-$m.v"
    echo "original $m original $out/src/original-$m.v"
  done
  for f in selfcheck/good/*.v; do echo "rewrite $(basename "$f" .v) good $f"; done
  grep -v '^#' selfcheck/bugs.txt | while read -r name m expect edit; do
    perl -pe "$edit" "$out/src/original-$m.v" > "$out/src/$name-$m.v"
    cmp -s "$out/src/original-$m.v" "$out/src/$name-$m.v" && echo "edit changed nothing: $name $m" >&2
    echo "$name $m $expect $out/src/$name-$m.v"
  done
  echo "slow_bug adder_pipe_64bit hidden selfcheck/slow_bug.v"
} | grep "^[^ ]* ${2:-[^ ]*} " > "$out/cases"

xargs -P 4 -L 1 bash -c 'one "$@"' _ < "$out/cases"
{
  echo "case,module,kind,valid,testbench_passes,cells,default,sizes,netlist,formal,lint_warnings,verdict,as_expected"
  while read -r name m _; do cat "$out/$name-$m/row"; done < "$out/cases"
} > "$out/selfcheck.csv"
column -s, -t "$out/selfcheck.csv"
[ "$(grep -c ',yes$' "$out/selfcheck.csv")" = "$(wc -l < "$out/cases")" ]
