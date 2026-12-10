#!/usr/bin/env bash
# #326: Given FACTORY_CHECK_TESTS with any value but off, or unset, then .factory/check.sh runs every test.
# "Every test": each *.test.sh under test/ records that it ran, the results have a line for each one, and the
# check prints no line that says it skipped the tests. The values are near misses of off, words that mean off
# elsewhere, control characters, bytes that aren't valid UTF-8, and a long value.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
CO="$FX/checkout"
fx_steps "$CO"
fx_rec_test "$CO" test/a.test.sh
fx_rec_test "$CO" test/deep/er/b.test.sh
fx_rec_test "$CO" test/acceptance/9-c.test.sh 1
want="$(printf '%s\n' test/a.test.sh test/acceptance/9-c.test.sh test/deep/er/b.test.sh)"

# run_case <name> <command that runs the check, with $FX/results as FACTORY_RESULTS>
run_case() {
  clear_records; rm -f "$FX/results"
  STATUS=0
  eval "$2" > "$OUT" 2>&1 || STATUS=$?
  [ "$(ran)" = "$want" ] || fail "with FACTORY_CHECK_TESTS $1, the tests that ran were: $(ran | tr '\n' ' ')"
  got="$(grep -E '^(pass|fail) test/' "$FX/results" 2>/dev/null | cut -d' ' -f2- | LC_ALL=C sort)"
  [ "$got" = "$want" ] || fail "with FACTORY_CHECK_TESTS $1, the results had lines for: $(tr '\n' ' ' <<<"$got")"
  grep -qxF 'pass test/a.test.sh' "$FX/results" || fail "with FACTORY_CHECK_TESTS $1, no pass line for a passing test"
  ! grep -i 'skip' "$OUT" | grep -qi 'test' || fail "with FACTORY_CHECK_TESTS $1, the check said it skipped the tests"
  [ "$STATUS" != 0 ] || fail "with FACTORY_CHECK_TESTS $1 and a failing test, the check passed"
}

run_case unset '(unset FACTORY_CHECK_TESTS; FACTORY_RESULTS="$FX/results" bash "$CHECK" "$CO")'
long="$(printf 'off%.0s' $(seq 1 3000))"
for v in "" on OFF Off oFF " off" "off " $'\toff' $'off\n' $'off\r' $'off\x1b' of offf "off off" o-f-f \
  0 1 false no none skip disabled $'\xff\xfe' $'off\xff' $'\xc3\x28' "$long"; do
  run_case "='$(printf '%q' "$v")'" 'FACTORY_CHECK_TESTS="$v" FACTORY_RESULTS="$FX/results" bash "$CHECK" "$CO"'
done
exit 0
