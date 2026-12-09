#!/usr/bin/env bash
# bench/run.sh: builder output that fails to parse as JSON, for any reason, isn't JSON. The run's line is written,
# with the gate from the output's text and null tokens and seconds, and the next runs go on. Nesting too deep for
# the parser is one such reason. Output that parses, but holds a string that UTF-8 can't encode, still gives a line
# of strict JSON. If python3 can't read the output at all, the line is written as for empty output.
source "$(dirname "$0")/../lib/factory.sh"
source "$ROOT/test/acceptance/221-lib.sh"

b_built 5 40 null "Body five."
b_variant_t
unset BENCH_PROMPT

# case_ <python expression for the output> <jq test>: the builder prints the expression's value; bench/run.sh runs
# issue 5 twice, exits 0, and writes 2 lines of strict JSON, for each of which the test holds.
case_() {
  rm -rf "$CALLS" "$RESULTS"; mkdir -p "$CALLS"
  python3 -c "import sys; sys.stdout.write($1)" > "$FX/builder-out" || fail "can't write the output: $1"
  run_bench --repo o/bench --variant t --runs 2 5
  expect_status 0
  [ "$(calls)" = 2 ] || fail "the builder ran $(calls) times, not 2, for $1: $(tail -n 5 "$OUT")"
  [ "$(results | wc -l | tr -d ' ')" = 2 ] || fail "not 2 results lines for $1: $(tail -n 5 "$OUT")"
  ! grep -q Traceback "$OUT" || fail "a traceback for $1: $(tail -n 5 "$OUT")"
  results | python3 -c '
import json, sys
def bad(c): raise ValueError(c)
for l in sys.stdin: json.loads(l, parse_constant=bad)' || fail "a results line isn't strict JSON for $1: $(results)"
  results | jq -se "all(.[]; $2)" > /dev/null || fail "the lines aren't $2 for $1: $(results)"
}

# deep: a depth at which this python3 refuses an object that holds a list nested that deep. Where the limit falls
# depends on the platform's stack, so the test finds it. Nothing when no depth up to 10^7 fails.
deep="$(python3 -c '
import json
n = 100000
while n <= 10 ** 7:
    try:
        json.loads("{\"x\":" + "[" * n + "]" * n + "}")
    except Exception:
        print(n)
        break
    n *= 10
' 2>/dev/null)"

text='.gate == "GATE: MERGED into milestone-1" and .tokens == null and .seconds == null'
none='.gate == "none" and .tokens == null and .seconds == null'
if [ -n "$deep" ]; then
  case_ "'{\"result\":\"GATE: MERGED into milestone-1\",\"duration_ms\":1000,\"x\":' + '[' * $deep + ']' * $deep + '}'" \
    "$none"
else
  echo "note: python3 parses every depth up to 10^7 here, so the case of an object too deep to parse is skipped" >&2
  deep=100000
fi
case_ "'GATE: MERGED into milestone-1\n' + '[' * $deep" "$text"
case_ "'GATE: MERGED into milestone-1\n' + '{\"a\":' * $deep" "$text"
case_ "'GATE: MERGED into milestone-1\n' + '[' * $deep + ']' * $deep" "$text"
case_ "'[' * $deep + ']' * $deep + '\nGATE: MERGED into milestone-1\n'" "$text"
case_ "'{\"result\":\"GATE: MERGED into milestone-1\",\"x\":' + '[' * 900 + ']' * 900 + ',\"duration_ms\":1000}'" \
  '.gate == "GATE: MERGED into milestone-1" and .seconds == 1'
case_ "'{\"result\":\"GATE: MERGED into \\\\ud800\",\"duration_ms\":1000}'" \
  '.gate == "GATE: MERGED into ?" and .seconds == 1'

# A python3 that crashes on the builder's output: the line is written as for empty output, and the next run goes on.
mkdir -p "$FX/py"
cat > "$FX/py/python3" <<EOF
#!/usr/bin/env bash
if [ "\${1-}" = -c ] && [ "\${3-}" = result ] && [ "\${7-}" != /dev/null ]; then echo crashed >&2; exit 139; fi
exec "$(command -v python3)" "\$@"
EOF
chmod +x "$FX/py/python3"
PATH="$FX/py:$PATH" case_ "'GATE: MERGED into milestone-1\n'" "$none"
grep -q "can't read the builder's output for issue 5, run 1: crashed" "$OUT" || fail "no message for a crash: $(cat "$OUT")"
exit 0
