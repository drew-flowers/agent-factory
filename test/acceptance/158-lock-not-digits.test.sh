#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #158: Given a value that isn't a run of digits, then lock-tests.sh refuses it as before.
# For FACTORY_LOCK_WAIT, each value of NOT_DIGITS in 158-lib.sh: lock-tests.sh exits 1 and names the setting, and
# locks nothing: no new commit, and no comment on the issue.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
source "$(dirname "$0")/158-lib.sh"
lock_repo
before="$(git -C "$WORK" rev-parse HEAD)"
for v in "${NOT_DIGITS[@]}"; do
  FACTORY_LOCK_WAIT="$v" fx_lock
  expect_status 1
  grep -qF FACTORY_LOCK_WAIT "$OUT" || fail "with FACTORY_LOCK_WAIT='$v', the refusal doesn't name FACTORY_LOCK_WAIT"
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "with FACTORY_LOCK_WAIT='$v', lock-tests.sh committed"
  [ -z "$(fx_comments 5)" ] || fail "with FACTORY_LOCK_WAIT='$v', lock-tests.sh commented on the issue"
done
exit 0
