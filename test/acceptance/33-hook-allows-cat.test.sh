#!/usr/bin/env bash
# #33: Given a locked checkout, when a Bash command runs cat on a file in ACCEPTANCE_DIR, then the hook exits 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_locked_checkout 5
for cmd in "cat test/acceptance/5.test.sh" "cat $WORK/test/acceptance/5.test.sh"; do
  fx_hook Bash "$cmd"
  [ "$STATUS" = 0 ] || fail "Bash '$cmd': expected exit 0, got $STATUS"
done
exit 0
