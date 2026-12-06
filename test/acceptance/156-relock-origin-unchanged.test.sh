#!/usr/bin/env bash
# #156: Given a branch with the lock commit, then a code commit, and no lock tag of issue N on origin, when
# `lock-tests.sh <N>` runs, then the branch on origin doesn't change.
# The cases are in 156-lib.sh. The lock workflow gives no answer. No branch on origin changes.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"
source "$(dirname "$0")/156-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    after_code "$1"
    before="$(git -C "$ORIGIN" for-each-ref --format='%(objectname) %(refname)' refs/heads)"
    FACTORY_LOCK_WAIT=1 fx_lock 5
    after="$(git -C "$ORIGIN" for-each-ref --format='%(objectname) %(refname)' refs/heads)"
    [ "$after" = "$before" ] || fail "origin's branches changed from: $before to: $after"
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in $AFTER_CODE_CASES; do run_case "$c"; done
exit 0
