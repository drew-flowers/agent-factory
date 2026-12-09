#!/usr/bin/env bash
# bench/report.sh: a value in bench/results.jsonl that isn't a finite number a float can hold (infinity, NaN, or an int
# too big for a float) doesn't count towards its field's median. The table still prints, and the median of two large
# values doesn't overflow.
source "$(dirname "$0")/../lib/factory.sh"
REPORT="$ROOT/bench/report.sh"
fx_repo main
mkdir -p "$WORK/bench"
big="1$(printf '%0400d' 0)"
{
  echo '{"variant":"v","gate":"none","seconds":4,"tokens":1.7e308}'
  for v in 1e400 -1e400 NaN Infinity -Infinity "$big" "-$big"; do
    echo "{\"variant\":\"v\",\"gate\":\"none\",\"seconds\":$v,\"tokens\":$v}"
  done
  echo '{"variant":"v","gate":"none","seconds":5,"tokens":1.7e308}'
  echo '{"variant":"w","gate":"none","seconds":NaN}'
  echo '{"variant":"w","gate":"none","seconds":1}'
  echo '{"variant":"w","gate":"none","seconds":2}'
} > "$WORK/bench/results.jsonl"

rc=0
(cd "$WORK" && bash "$REPORT") > "$OUT" 2>&1 || rc=$?
[ "$rc" = 0 ] || fail "bench/report.sh exited $rc: $(cat "$OUT")"
# The columns are Variant, Runs, Merged, Seconds, Tokens, in the order of the first line's fields.
row() { grep "^| $1 |" "$OUT" | tr -d ' '; }
want="|v|9|0|4.5|$(python3 -c 'print(int(1.7e308))')|"
[ "$(row v)" = "$want" ] || fail "row v is $(row v), not $want: $(cat "$OUT")"
[ "$(row w)" = "|w|3|0|1.5|-|" ] || fail "row w is $(row w), not |w|3|0|1.5|-|: $(cat "$OUT")"
exit 0
