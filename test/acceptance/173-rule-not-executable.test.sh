#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given a file in .factory/rules/ that isn't executable, then the check doesn't run it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
ran="$FX/ran"
fx_rule c.sh "touch '$ran'; echo 'c.sh:1: bad: do y'; exit 1" 644
run_check
[ ! -e "$ran" ] || fail "the check ran a file that isn't executable"
expect_status 0
expect_no_rule_fail
exit 0
