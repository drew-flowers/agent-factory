#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given no .factory/rules/ folder, then the check runs as before: it passes, writes the test's result, and
# writes no fail line.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
run_check
expect_status 0
expect_line "CHECK PASSED"
expect_result_line "pass test/t.test.sh"
! grep -q '^fail' "$RESULTS" || fail "the results file has a fail line:
$(cat "$RESULTS")"
exit 0
