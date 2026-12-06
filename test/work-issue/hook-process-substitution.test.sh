#!/usr/bin/env bash
# The test-lock hook splits a command the way the shell does: the command inside a process substitution, <( ... ) or
# >( ... ), is a simple command of its own, even with a word before it.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_locked_checkout 5
t=test/acceptance/5.test.sh
for cmd in "cat <(rm $t)" "diff <(rm $t) x" "echo >(rm $t)" "tee >(rm $t) < x"; do
  fx_hook Bash "$cmd"
  [ "$STATUS" = 2 ] || fail "expected exit 2, got $STATUS: $cmd"
done
exit 0
