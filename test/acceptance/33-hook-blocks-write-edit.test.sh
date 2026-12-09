#!/usr/bin/env bash
# #33: Given a locked checkout, when the Write or Edit tool targets a file in ACCEPTANCE_DIR, then the hook
# exits 2. Both an absolute path and one relative to the checkout.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_locked_checkout 5
for tool in Write Edit; do
  for path in "$WORK/test/acceptance/5.test.sh" "test/acceptance/5.test.sh" "$WORK/test/acceptance/new.test.sh"; do
    fx_hook "$tool" "$path"
    [ "$STATUS" = 2 ] || fail "$tool on $path: expected exit 2, got $STATUS"
  done
done
exit 0
