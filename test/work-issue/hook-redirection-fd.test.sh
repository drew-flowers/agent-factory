#!/usr/bin/env bash
# The test-lock hook reads a redirection's fd number as part of the redirection, not as a word of the command: in
# "cp x <test> 2>/dev/null" the locked test is still cp's target.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_locked_checkout 5
t=test/acceptance/5.test.sh
for cmd in "cp x $t 2>/dev/null" "cp x $t 2> err" "mv x $t 1>out" "cp x $t 2>&1" "cp x $t 2>>err"; do
  fx_hook Bash "$cmd"
  [ "$STATUS" = 2 ] || fail "expected exit 2, got $STATUS: $cmd"
done
exit 0
