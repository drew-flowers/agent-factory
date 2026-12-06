#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given .factory/rules/a.sh, which prints `x.sh:1: bad: do y` and exits 1, and FACTORY_RESULTS set to a
# file, when the check runs, then the file has the line `fail rule:a.sh`.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
fx_rule a.sh "echo 'x.sh:1: bad: do y'; exit 1"
run_check
expect_status 1
expect_result_line "fail rule:a.sh"
exit 0
