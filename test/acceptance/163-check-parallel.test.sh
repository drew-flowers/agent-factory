#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #163: Given tests that record when they start and end, when .factory/check.sh runs them, then:
# - with FACTORY_CHECK_JOBS=2 and four tests, no more than two of them run at the same time, and at some point two
#   do. With FACTORY_CHECK_JOBS=1, the tests run one at a time.
# - with no FACTORY_CHECK_JOBS, the check runs as many tests at once as the machine has CPUs, on Linux and on macOS.
#   The checkout has two more tests than the machine has CPUs. An empty FACTORY_CHECK_JOBS is no value.
# - with two tests that each print several lines, the output shows each test's lines together, followed by its ok
#   or FAIL line, in path order. The tests run at the same time, print to stdout and stderr, and the first in path
#   order finishes last.
# - with tests that pass and fail and FACTORY_RESULTS set, the results file has the same lines as a run with
#   FACTORY_CHECK_JOBS=1, in path order. The tests that come first in path order finish last in a parallel run.
# - with a failing test, the check exits 1 and lists the test after CHECK FAILED, as before. The tests run at the
#   same time, and the failing one finishes last.
# A test doesn't sleep to keep the others waiting. It waits until as many tests run as the check may run at once, or
# until every test has started. Then it holds for a moment, so that a test the check shouldn't start yet would start.
# A test that must finish after others waits until they are done, if they started. The check's shellcheck and
# ste-lint steps are stubs.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/163-lib.sh"
source "$(dirname "$0")/319-lib.sh"
stub_shellcheck
stub_ste_lint "$CO"
mkdir -p "$REC/started" "$REC/done"

# fx_hold_test <path under the checkout> <exit status> <names of the tests it finishes after> [line...]
# Write a test that marks itself as started and running, and records how many tests are running. It waits until
# $HOLD_TARGET tests run or all $HOLD_TOTAL tests have started, prints each line with a short pause between them,
# the even ones to stderr, and holds. Then it waits until each test that it finishes after is done, if that test
# started, records the count again, stops running, and exits with the status. A test's name is its path with each
# / and space made _. The names are separated by spaces.
fx_hold_test() {
  local path="$1" rc="$2" after="$3" name line a i=0
  shift 3
  name="${path//[\/ ]/_}"
  mkdir -p "$CO/${path%/*}"
  {
    printf '#!/usr/bin/env bash\n'
    printf "rec='%s'; me='%s'\n" "$REC" "$name"
    printf '%s\n' \
      'count() { local f=("$rec/$1"/*); if [ -e "${f[0]}" ]; then echo "${#f[@]}"; else echo 0; fi; }' \
      ': > "$rec/started/$me"; : > "$rec/running/$me"' \
      'count running >> "$rec/counts"' \
      'i=0' \
      'while [ "$(count running)" -lt "$HOLD_TARGET" ] && [ "$(count started)" -lt "$HOLD_TOTAL" ] && [ "$i" -lt 500 ]; do' \
      '  sleep 0.02; i=$((i + 1))' \
      'done'
    for line in "$@"; do
      i=$((i + 1))
      if [ $((i % 2)) = 0 ]; then printf "echo '%s' >&2\n" "$line"; else printf "echo '%s'\n" "$line"; fi
      printf 'sleep 0.05\n'
    done
    printf 'sleep 0.3\n'
    for a in $after; do
      printf 'i=0\nwhile [ -e "$rec/started/%s" ] && [ ! -e "$rec/done/%s" ] && [ "$i" -lt 500 ]; do\n' "$a" "$a"
      printf '  sleep 0.02; i=$((i + 1))\ndone\n'
    done
    printf '%s\n' 'count running >> "$rec/counts"' 'rm "$rec/running/$me"; : > "$rec/done/$me"'
    printf 'exit %s\n' "$rc"
  } > "$CO/$path"
}

# fresh_tests: remove the checkout's tests, for the next case.
fresh_tests() { rm -rf "$CO/test" && mkdir -p "$CO/test" || fail "can't clear the checkout's tests"; }

# run_hold <FACTORY_CHECK_JOBS, or "unset"> <tests that run at once> <tests in all> [results file]: run the check as
# run_check does, with tests that wait until <tests that run at once> of them run, or until all have started.
run_hold() {
  rm -f "$REC/started/"* "$REC/done/"*
  export HOLD_TARGET="$2" HOLD_TOTAL="$3"
  run_check "$1" "${4:-}"
}

# At most FACTORY_CHECK_JOBS at once.
for i in 1 2 3 4; do fx_hold_test "test/t$i.test.sh" 0 ""; done
run_hold 2 2 4
expect_status 0
m="$(max_running)"
[ "$m" = 2 ] || fail "with FACTORY_CHECK_JOBS=2, at most $m tests ran at once, not 2:
$(cat "$REC/counts")"
run_hold 1 1 4
expect_status 0
m="$(max_running)"
[ "$m" = 1 ] || fail "with FACTORY_CHECK_JOBS=1, $m tests ran at once, not 1"

# With no FACTORY_CHECK_JOBS, as many as the machine has CPUs.
fresh_tests
n="$(cpus)"
[[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -gt 0 ] || fail "can't tell how many CPUs the machine has: $n"
for i in $(seq 1 $((n + 2))); do fx_hold_test "test/t$i.test.sh" 0 ""; done
for jobs in unset ""; do
  run_hold "$jobs" "$n" $((n + 2))
  expect_status 0
  m="$(max_running)"
  [ "$m" = "$n" ] || fail "with FACTORY_CHECK_JOBS ${jobs:-empty}, at most $m tests ran at once, not the machine's $n CPUs"
done

# Each test's lines together, in path order.
fresh_tests
fx_hold_test "test/t1.test.sh" 1 "test_t2.test.sh" "t1: one" "t1: two" "t1: three" "t1: four"
fx_hold_test "test/t2.test.sh" 0 "" "t2: one" "t2: two" "t2: three" "t2: four"
run_hold 2 2 2
expect_status 1
expect_overlap
want="$(printf '%s\n' "t1: one" "t1: two" "t1: three" "t1: four" "FAIL test/t1.test.sh" \
  "t2: one" "t2: two" "t2: three" "t2: four" "ok   test/t2.test.sh")"
got="$(grep -E '^(t[12]: |ok   test/|FAIL test/)' "$OUT")"
[ "$got" = "$want" ] || fail "the tests' lines aren't grouped in path order:
$(diff <(echo "$want") <(echo "$got"))"

# The results in path order, the same as a serial run's.
fresh_tests
fx_hold_test "test/a/1.test.sh" 1 "test_a_2.test.sh"
fx_hold_test "test/a/2.test.sh" 0 "test_b_3.test.sh"
fx_hold_test "test/b/3.test.sh" 1 "test_b_4.test.sh"
fx_hold_test "test/b/4.test.sh" 0 ""
fx_hold_test "test/c5.test.sh" 0 ""
run_hold 1 1 5 "$FX/serial"
expect_status 1
want="$(printf '%s\n' "fail test/a/1.test.sh" "pass test/a/2.test.sh" "fail test/b/3.test.sh" "pass test/b/4.test.sh" \
  "pass test/c5.test.sh")"
[ "$(cat "$FX/serial")" = "$want" ] || fail "with FACTORY_CHECK_JOBS=1, the results aren't the tests in path order:
$(cat "$FX/serial")"
for jobs in 4 unset; do
  if [ "$jobs" = unset ]; then target="$n"; else target="$jobs"; fi
  run_hold "$jobs" "$target" 5 "$FX/parallel"
  expect_status 1
  [ "$jobs" = unset ] || expect_overlap
  cmp -s "$FX/serial" "$FX/parallel" || fail "with FACTORY_CHECK_JOBS=$jobs, the results differ from a run with 1:
$(diff "$FX/serial" "$FX/parallel")"
done

# CHECK FAILED lists the failing test.
fresh_tests
fx_hold_test "test/t1.test.sh" 0 ""
fx_hold_test "test/t2.test.sh" 1 "test_t1.test.sh test_t3.test.sh"
fx_hold_test "test/t3.test.sh" 0 ""
run_hold 3 3 3
expect_status 1
expect_overlap
after="$(sed -n '/^CHECK FAILED$/,$p' "$OUT")"
[ -n "$after" ] || fail "no CHECK FAILED line"
echo "$after" | grep -qxF -- "- test: test/t2.test.sh" || fail "the failing test isn't listed after CHECK FAILED"
! echo "$after" | grep -qE 'test/t[13]\.test\.sh' || fail "a passing test is listed after CHECK FAILED"
exit 0
