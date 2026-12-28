#!/usr/bin/env bash
# The visible part for every submission so far. Writes results/visible.csv and results/logs/.
# judge_all.sh hidden   also runs the hidden referee on every accepted submission: results/hidden.csv
set -u
cd "$(dirname "$0")"; mkdir -p results/logs out
one() {
  local turn=${1#submissions/turn}; local m; m=$(basename "$1" .v); turn=${turn%%/*}
  ./judge.sh "$m" "$1" "out/turn$turn/$m"
  # shellcheck disable=SC1090
  . "out/turn$turn/$m/verdict"
  sed "s#$PWD#.#g; s#/tmp/tmp\.[A-Za-z0-9]*#.#g" "out/turn$turn/$m/log" | head -c 3000 > "results/logs/turn$turn-$m.txt"
  echo "$turn,$m,$valid,$passes,$cells" > "out/turn$turn/$m/row"
}
hidden() { echo "$1,$(./referee/referee.sh "$2" "out/turn$1/$2/design.v" "out/hidden/turn$1-$2")" > "out/turn$1/$2/hidden"; }
export -f one hidden
ls submissions/turn*/*.v | xargs -P 4 -I{} bash -c 'one {}'
{ echo turn,module,valid,testbench_passes,cells; cat out/turn*/*/row | sort -t, -k1,1n -k2,2; } > results/visible.csv
if [ "${1:-}" = hidden ]; then
  python3 agent.py accepted | xargs -P 4 -L 1 bash -c 'hidden "$@"' _
  { echo turn,module,default,sizes,netlist,formal,lint_warnings,verdict; cat out/turn*/*/hidden | sort -t, -k1,1n -k2,2; } > results/hidden.csv
fi
cat results/visible.csv
