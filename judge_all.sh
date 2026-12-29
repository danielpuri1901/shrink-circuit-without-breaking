#!/usr/bin/env bash
# judge_all.sh RUN          the visible part for every new submission of a run: results/visible.csv and results/logs/
# judge_all.sh RUN hidden MODULE   the hidden referee on every accepted submission of one module: results/hidden.csv
set -eu
cd "$(dirname "$0")"; export run=runs/$1; mkdir -p "$run/results/logs" out
[ -d "$run/submissions" ] || exit 0
[ -f "$run/results/visible.csv" ] || cp baseline/visible.csv "$run/results/visible.csv"
visible() {
  local o=out/$1-$2; ./judge.sh "$2" "$run/submissions/turn$1/$2.v" "$o"
  # shellcheck disable=SC1091
  . "$o/verdict"
  sed "s#$PWD#.#g; s#/tmp/tmp\.[A-Za-z0-9]*#.#g" "$o/log" | head -c 3000 > "$run/results/logs/turn$1-$2.txt"
  echo "$1,$2,$valid,$passes,$cells" > "$o/row"
}
hidden() {
  local o=out/$1-$2; ./judge.sh "$2" "$run/submissions/turn$1/$2.v" "$o"
  echo "$1,$2,$(./referee/referee.sh "$2" "$o/design.v" "$o/referee" | cut -d, -f2-)" > "$o/row"
}
export -f visible hidden
if [ "${2:-}" = hidden ]; then
  rm -rf out; mkdir out
  python3 agent.py accepted "$1" | grep " $3\$" > out/list || true
  [ -s out/list ] || exit 0
  xargs -P 4 -L 1 bash -c 'hidden "$@"' _ < out/list
  { echo turn,module,default,sizes,netlist,formal,lint_warnings,verdict; cat out/*/row | sort -t, -k1,1n -k2,2; } > "$run/results/hidden.csv"
  cat "$run/results/hidden.csv"; exit
fi
for f in "$run"/submissions/turn*/*.v; do
  t=$(basename "$(dirname "$f")"); m=$(basename "$f" .v)
  grep -q "^${t#turn},$m," "$run/results/visible.csv" || echo "${t#turn} $m"
done > out/new
[ -s out/new ] || exit 0
xargs -P 4 -L 1 bash -c 'visible "$@"' _ < out/new
cat out/*/row | sort -t, -k1,1n -k2,2 >> "$run/results/visible.csv"
cat "$run/results/visible.csv"
