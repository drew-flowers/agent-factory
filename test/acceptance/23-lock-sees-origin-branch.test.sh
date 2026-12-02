#!/usr/bin/env bash
# #23: Given acceptance/<N> on origin, and no local branch or remote-tracking ref for it in the clone, when
# lock-tests.sh runs with no amendment open, then it exits 1 and pushes nothing.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
# Another session locked #5 earlier: origin has the lock branch, and this clone has never fetched it.
git -C "$ORIGIN" update-ref refs/heads/acceptance/5 "$(git -C "$ORIGIN" rev-parse refs/heads/main)" || fail "update-ref"
git -C "$WORK" rev-parse -q --verify refs/remotes/origin/acceptance/5 >/dev/null && fail "the clone already has the ref"
git -C "$WORK" rev-parse -q --verify refs/heads/acceptance/5 >/dev/null && fail "the clone already has the branch"
refs() { git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)'; }
before="$(refs)"
fx_write_test 5 'exit 0'
fx_lock
expect_status 1
[ "$(refs)" = "$before" ] || fail "lock-tests.sh pushed. Origin's refs are now:
$(refs)"
