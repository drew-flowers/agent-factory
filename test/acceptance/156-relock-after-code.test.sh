#!/usr/bin/env bash
# #156: Given a branch with the lock commit, then a code commit, and no lock tag of issue N on origin, when
# `lock-tests.sh <N>` runs, then it posts `factory-lock: <the lock commit>` on issue N. It makes no new commit.
# The lock workflow gives no answer, as in the case that got the issue stuck. The cases are in 156-lib.sh. In
# "asked", an earlier run's comment for the lock commit is already there, so this run's ask is a second one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"
source "$(dirname "$0")/156-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    after_code "$1"
    before="$(lock_asks "$LOCK")"
    FACTORY_LOCK_WAIT=1 fx_lock 5
    [ "$(lock_asks "$LOCK")" = $((before + 1)) ] \
      || fail "no new comment 'factory-lock: $LOCK' on issue 5: $(fx_comments 5)"
    [ "$(lock_asks "$HEAD_SHA")" = 0 ] || fail "it asked to lock the code commit $HEAD_SHA"
    [ "$(git -C "$WORK" rev-parse HEAD)" = "$HEAD_SHA" ] || fail "the branch's head moved from $HEAD_SHA"
    git -C "$WORK" diff --cached --quiet || fail "it left changes staged"
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in $AFTER_CODE_CASES; do run_case "$c"; done
exit 0
