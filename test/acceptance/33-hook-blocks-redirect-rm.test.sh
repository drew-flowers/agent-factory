#!/usr/bin/env bash
# #33: Given a locked checkout, when a Bash command redirects into a file in ACCEPTANCE_DIR with >, or runs rm
# on one, then the hook exits 2. Each command is checked on its own, so each rule needs its own case.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_locked_checkout 5
for cmd in \
  "echo 'exit 0' > test/acceptance/5.test.sh" \
  "echo 'exit 0' >test/acceptance/5.test.sh" \
  "rm test/acceptance/5.test.sh" \
  "rm -f $WORK/test/acceptance/5.test.sh"; do
  fx_hook Bash "$cmd"
  [ "$STATUS" = 2 ] || fail "Bash '$cmd': expected exit 2, got $STATUS"
done
exit 0
