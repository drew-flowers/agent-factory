#!/usr/bin/env bash
# #326: Given FACTORY_CHECK_TESTS=off, when .factory/check.sh runs, then it runs no *.test.sh. It still runs
# bash -n, shellcheck, the rules and the ste selftest, prints that it skipped the tests, and writes no pass line to
# FACTORY_RESULTS.
# Given FACTORY_CHECK_TESTS=off and a failing step that isn't a test, then the check fails. Each step fails in a
# case of its own: syntax, shellcheck, the ste selftest and a rule.
# 326-lib.sh says how the test sees each step and test run. "Prints that it skipped the tests": a line of the
# output says "skip" and "test", in any case. The checkout has tests at two depths under test/, and one that fails.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
CO="$FX/checkout"
fx_steps "$CO"
fx_rec_test "$CO" test/a.test.sh
fx_rec_test "$CO" test/deep/er/b.test.sh
fx_rec_test "$CO" test/acceptance/9-c.test.sh 1

# run_off: run the check on the checkout with FACTORY_CHECK_TESTS=off and a results file, $FX/results.
run_off() {
  clear_records; rm -f "$FX/results"
  STATUS=0
  FACTORY_CHECK_TESTS=off FACTORY_RESULTS="$FX/results" bash "$CHECK" "$CO" > "$OUT" 2>&1 || STATUS=$?
}

run_off
expect_status 0
[ -z "$(ran)" ] || fail "with FACTORY_CHECK_TESTS=off, these tests ran: $(ran | tr '\n' ' ')"
for s in rule shellcheck ste; do
  grep -qxF "$s" "$REC/steps" || fail "with FACTORY_CHECK_TESTS=off, the step '$s' didn't run"
done
grep -i 'skip' "$OUT" | grep -qi 'test' || fail "with FACTORY_CHECK_TESTS=off, the check didn't say it skipped the tests"
[ -f "$FX/results" ] || fail "with FACTORY_CHECK_TESTS=off, the check wrote no results file"
! grep -q '^pass ' "$FX/results" || fail "with FACTORY_CHECK_TESTS=off, the results have a pass line: $(cat "$FX/results")"

# bash -n: a script it rejects makes the check fail, and the results say "fail syntax".
printf 'if then fi (\n' > "$CO/broken.sh"
run_off
[ "$STATUS" != 0 ] || fail "with FACTORY_CHECK_TESTS=off and a script with bad syntax, the check passed"
grep -qxF 'fail syntax' "$FX/results" || fail "with FACTORY_CHECK_TESTS=off and bad syntax, no 'fail syntax' result"
[ -z "$(ran)" ] || fail "with FACTORY_CHECK_TESTS=off and bad syntax, these tests ran: $(ran | tr '\n' ' ')"
rm -f "$CO/broken.sh"

for s in shellcheck ste rule; do
  : > "$REC/fail/$s"
  run_off
  [ "$STATUS" != 0 ] || fail "with FACTORY_CHECK_TESTS=off and a failing step '$s', the check passed"
  [ -z "$(ran)" ] || fail "with FACTORY_CHECK_TESTS=off and a failing step '$s', these tests ran: $(ran | tr '\n' ' ')"
  rm -f "$REC/fail/$s"
done
exit 0
