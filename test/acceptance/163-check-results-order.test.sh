#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #163: Given tests that pass and fail, when the check runs with FACTORY_RESULTS set, then the results file has the
# same lines as a run with FACTORY_CHECK_JOBS=1, in path order.
# The tests that come first in path order take longest, so a parallel run finishes them last.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/163-lib.sh"
fx_rec_test "test/a/1.test.sh" 3 1
fx_rec_test "test/a/2.test.sh" 2 0
fx_rec_test "test/b/3.test.sh" 1 1
fx_rec_test "test/b/4.test.sh" 0 0
fx_rec_test "test/c5.test.sh" 0 0
run_check 1 "$FX/serial"
expect_status 1
want="$(printf '%s\n' "fail test/a/1.test.sh" "pass test/a/2.test.sh" "fail test/b/3.test.sh" "pass test/b/4.test.sh" \
  "pass test/c5.test.sh")"
[ "$(cat "$FX/serial")" = "$want" ] || fail "with FACTORY_CHECK_JOBS=1, the results aren't the tests in path order:
$(cat "$FX/serial")"
for jobs in 4 unset; do
  run_check "$jobs" "$FX/parallel"
  expect_status 1
  [ "$jobs" = unset ] || expect_overlap
  cmp -s "$FX/serial" "$FX/parallel" || fail "with FACTORY_CHECK_JOBS=$jobs, the results differ from a run with 1:
$(diff "$FX/serial" "$FX/parallel")"
done
exit 0
