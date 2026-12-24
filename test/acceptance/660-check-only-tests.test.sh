#!/usr/bin/env bash
# #660: FACTORY_ONLY_TESTS names the only tests that this repo's .factory/check.sh runs, one path a line. The steps
# that aren't tests still run. A line that isn't empty and names no test fails the check. The tests don't see the
# setting. The top comment of this repo's check, and of the template, names it.
# One checkout, with the fakes of 326-lib.sh, serves each rule.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
unset FACTORY_ONLY_TESTS FACTORY_CHECK_TESTS FACTORY_CHECK_SHARD FACTORY_CHECK_JOBS
CO="$FX/checkout"
RESULTS="$FX/results"
fx_steps "$CO"

# run_check: run the check on the checkout, with the settings of the caller's shell. Sets STATUS; the output is in
# $OUT and the results in $RESULTS.
run_check() {
  clear_records; rm -f "$RESULTS"
  STATUS=0
  FACTORY_RESULTS="$RESULTS" bash "$CHECK" "$CO" > "$OUT" 2>&1 || STATUS=$?
}

# expect_ran <paths, one a line> <what>: exactly these tests ran, each once, and the results have a pass line for
# each of them and no line for another test.
expect_ran() {
  local want got lines
  want="$(printf '%s' "$1" | LC_ALL=C sort)"
  got="$(ran)"
  [ "$got" = "$want" ] || fail "$2: expected these tests to run:
$want
but these ran:
$got"
  lines="$(LC_ALL=C grep -a '^[a-z]* test/' "$RESULTS" | LC_ALL=C sort)"
  want="$(printf '%s' "$want" | sed 's/^/pass /')"
  [ "$lines" = "$want" ] || fail "$2: the results have these lines for tests:
$lines"
}

a=test/a.test.sh b=test/b.test.sh nine=test/acceptance/9.test.sh spaced='test/with space.test.sh'
for t in "$a" "$b" "$nine"; do fx_rec_test "$CO" "$t"; done

# The example: one of three tests.
FACTORY_ONLY_TESTS="$a" run_check
expect_status 0
expect_ran "$a" "with FACTORY_ONLY_TESTS=$a"

# Each value whose lines each name a test.
fx_rec_test "$CO" "$spaced"
all="$(printf '%s\n' "$a" "$b" "$nine" "$spaced")"
one_twice="$(printf '%s\n%s' "$a" "$a")"
with_empty="$(printf '%s\n\n%s' "$a" "$b")"
FACTORY_ONLY_TESTS="$all" run_check
expect_status 0; expect_ran "$all" "with every path"
FACTORY_ONLY_TESTS="$one_twice" run_check
expect_status 0; expect_ran "$a" "with one path on two lines"
FACTORY_ONLY_TESTS="$with_empty" run_check
expect_status 0; expect_ran "$(printf '%s\n' "$a" "$b")" "with an empty line between two paths"
FACTORY_ONLY_TESTS="$b"$'\n' run_check
expect_status 0; expect_ran "$b" "with a newline after the last line"
FACTORY_ONLY_TESTS="$spaced" run_check
expect_status 0; expect_ran "$spaced" "with a path that has a space"
run_check
expect_status 0; expect_ran "$all" "with FACTORY_ONLY_TESTS unset"
FACTORY_ONLY_TESTS="" run_check
expect_status 0; expect_ran "$all" "with FACTORY_ONLY_TESTS empty"

# A failing step that isn't a test still fails the run.
: > "$REC/fail/shellcheck"
FACTORY_ONLY_TESTS="$a" run_check
expect_status 1
grep -qxF 'fail shellcheck' "$RESULTS" || fail "with a failing shellcheck, the results have no line: fail shellcheck"
rm -f "$REC/fail/shellcheck"

# A line that names no test, alone and before a line that names a passing test. test/lib.sh is a file that isn't a
# test. The last line ends in the first byte of a two-byte UTF-8 character, and runs in a UTF-8 locale.
fx_rec_test "$CO" test/lib.sh
for bad in test/none.test.sh test/lib.sh "./$a" " $a" $'test/\xff.test.sh' $'test/a\xc3'; do
  for also in "" "$b"; do
    value="$bad${also:+$'\n'$also}"
    LC_ALL=C.UTF-8 FACTORY_ONLY_TESTS="$value" run_check
    what="with the line '$bad'${also:+ before $also}"
    [ "$STATUS" = 1 ] || fail "$what: expected exit status 1, got $STATUS"
    LC_ALL=C grep -aqxF -- "fail $bad" "$RESULTS" || fail "$what: the results have no line: fail $bad"
    LC_ALL=C grep -aqF -- "$bad" "$OUT" || fail "$what: the output doesn't print the line"
    [ "$(ran)" = "$also" ] || fail "$what: these tests ran: $(ran)"
    [ -z "$also" ] || grep -qxF "pass $also" "$RESULTS" || fail "$what: the results have no line: pass $also"
  done
done
rm -f "$CO/test/lib.sh"

# FACTORY_CHECK_TESTS=off runs no test.
FACTORY_CHECK_TESTS=off FACTORY_ONLY_TESTS="$a" run_check
expect_status 0; expect_ran "" "with FACTORY_CHECK_TESTS=off"

# Two shares run the three named tests of four once each.
: > "$FX/ran-shares"
for share in 1/2 2/2; do
  FACTORY_CHECK_SHARD="$share" FACTORY_ONLY_TESTS="$(printf '%s\n' "$a" "$b" "$spaced")" run_check
  expect_status 0
  ran >> "$FX/ran-shares"
done
[ "$(LC_ALL=C sort "$FX/ran-shares")" = "$(printf '%s\n' "$a" "$b" "$spaced")" ] \
  || fail "the shares 1/2 and 2/2 ran: $(cat "$FX/ran-shares")"

# A test doesn't see the setting.
printf '#!/usr/bin/env bash\necho "${FACTORY_ONLY_TESTS-unset}" > %q\n' "$FX/seen" > "$CO/$a"
FACTORY_ONLY_TESTS="$a" run_check
expect_status 0
[ "$(cat "$FX/seen" 2>/dev/null)" = unset ] || fail "the test saw FACTORY_ONLY_TESTS: $(cat "$FX/seen" 2>/dev/null)"

# The comment at the top of each check names the setting.
for f in .factory/check.sh skills/shape/templates/check.sh; do
  awk '!/^#/ { exit } { print }' "$ROOT/$f" > "$FX/top"
  grep -qF FACTORY_ONLY_TESTS "$FX/top" || fail "the comment at the top of $f doesn't name FACTORY_ONLY_TESTS"
done
exit 0
