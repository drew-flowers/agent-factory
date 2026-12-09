#!/usr/bin/env bash
# bench/run.sh: a number in the builder's JSON output that isn't a finite number a float can hold (infinity, NaN, or
# an int too big for a float) counts as missing: its field is null, the run's line is written, and the next runs go
# on. A sum of tokens that overflows is null too. Every line is strict JSON.
source "$(dirname "$0")/../lib/factory.sh"
source "$ROOT/test/acceptance/221-lib.sh"

b_built 5 40 null "Body five."
b_variant_t
unset BENCH_PROMPT
big="1$(printf '%0400d' 0)"

# out <duration_ms> <input_tokens> <output_tokens>: the builder's output, with those JSON values.
out() {
  printf '{"result":"GATE: MERGED into milestone-1","duration_ms":%s,"usage":{"input_tokens":%s,"output_tokens":%s}}\n' \
    "$1" "$2" "$3" > "$FX/builder-out"
}
# expect_line_is <jq test>: bench/run.sh wrote 2 lines, each strict JSON, and the test holds for each.
expect_lines() {
  expect_status 0
  [ "$(calls)" = 2 ] || fail "the builder ran $(calls) times, not 2: $(cat "$OUT")"
  [ "$(results | wc -l | tr -d ' ')" = 2 ] || fail "not 2 results lines: $(results)"
  results | python3 -c '
import json, sys
def bad(c): raise ValueError(c)
for l in sys.stdin: json.loads(l, parse_constant=bad)' || fail "a results line isn't strict JSON: $(results)"
  results | jq -se "all(.[]; $1)" > /dev/null || fail "the lines aren't $1: $(results)"
}
# case_ <duration_ms> <input_tokens> <output_tokens> <jq test>
case_() {
  rm -rf "$CALLS" "$RESULTS"; mkdir -p "$CALLS"
  out "$1" "$2" "$3"
  run_bench --repo o/bench --variant t --runs 2 5
  expect_lines "$4"
}

for v in 1e400 -1e400 NaN Infinity -Infinity "$big" "-$big"; do
  case_ "$v" 1 2 '.seconds == null and .tokens == 3 and .gate == "GATE: MERGED into milestone-1"'
  case_ 2500 "$v" 2 '.seconds == 2.5 and .tokens == 2'
done
case_ 2500 1.7e308 1.7e308 '.seconds == 2.5 and .tokens == null'
case_ 2500 "$big" "$big" '.seconds == 2.5 and .tokens == null'
case_ 1.7e308 1 2 '.seconds != null and .tokens == 3'
exit 0
