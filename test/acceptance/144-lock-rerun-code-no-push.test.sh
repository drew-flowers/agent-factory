#!/usr/bin/env bash
# #144: Given a hand-made lock commit, when `lock-tests.sh <N>` runs, then origin's copy of the branch doesn't
# change. No `factory-lock:` comment appears on issue N.
# The cases are in 144-lib.sh. In "pushed-older", origin's copy is an earlier commit than the clone's, and stays
# so. In the others, origin has the branch at the lock commit or not at all, and that stays so too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    setup_case "$1"
    hand_change "$1"
    before="$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH" || true)"
    fx_lock 5
    after="$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH" || true)"
    [ "$after" = "$before" ] || fail "origin's $BRANCH moved from '$before' to '$after'"
    [ -z "$(lock_comments)" ] || fail "a factory-lock: comment appeared: $(lock_comments)"
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in $CODE_CASES; do run_case "$c"; done
exit 0
