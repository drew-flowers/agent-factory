#!/usr/bin/env bash
# bench/report.sh: a line of bench/results.jsonl that fails to parse as JSON, for any reason, such as nesting too
# deep for the parser, isn't JSON: the script exits 1 with its own message and no traceback. A line that parses, but
# holds a string that UTF-8 can't encode, still prints in the table.
source "$(dirname "$0")/../lib/factory.sh"
REPORT="$ROOT/bench/report.sh"
fx_repo main
mkdir -p "$WORK/bench"

# report <python expression for the file>: write bench/results.jsonl, run bench/report.sh, and set rc.
report() {
  python3 -c "import sys; sys.stdout.write($1)" > "$WORK/bench/results.jsonl" || fail "can't write the file: $1"
  rc=0
  (cd "$WORK" && bash "$REPORT") > "$OUT" 2>&1 || rc=$?
}
ok='{"variant":"v","gate":"none","seconds":1}\n'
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
cases=()
if [ -n "$deep" ]; then
  cases+=("'{\"variant\":\"v\",\"x\":' + '[' * $deep + ']' * $deep + '}'")
else
  echo "note: python3 parses every depth up to 10^7 here, so the case of an object too deep to parse is skipped" >&2
  deep=100000
fi
cases+=("'[' * $deep" "'{\"a\":' * $deep" "'[' * $deep + ']' * $deep")
for bad in "${cases[@]}"; do
  report "'$ok' + $bad + '\n'"
  [ "$rc" = 1 ] || fail "bench/report.sh exited $rc, not 1, for $bad: $(tail -n 3 "$OUT")"
  ! grep -q Traceback "$OUT" || fail "a traceback for $bad: $(tail -n 3 "$OUT")"
  grep -q "line 2 of bench/results.jsonl isn't a JSON object with a variant" "$OUT" \
    || fail "no message for $bad: $(tail -n 3 "$OUT")"
done

report "'{\"variant\":\"a\\\\ud800b\",\"gate\":\"GATE: MERGED \\\\udfff\",\"seconds\":2}\n' + '$ok'"
[ "$rc" = 0 ] || fail "bench/report.sh exited $rc for a lone surrogate: $(cat "$OUT")"
! grep -q Traceback "$OUT" || fail "a traceback for a lone surrogate: $(cat "$OUT")"
[ "$(grep -c '^| ' "$OUT")" = 3 ] || fail "not a header and 2 rows for a lone surrogate: $(cat "$OUT")"
grep '^| a' "$OUT" | grep -q '| 1 | 1 | 2 |$' || fail "the row with a lone surrogate is wrong: $(cat "$OUT")"
exit 0
