#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given a rule that prints nothing and exits 0, then the check doesn't fail because of it, and the results
# file has no `fail rule:` line for it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
fx_rule a.sh "exit 0"
run_check
expect_status 0
expect_no_rule_fail
expect_result_line "pass test/t.test.sh"
exit 0
