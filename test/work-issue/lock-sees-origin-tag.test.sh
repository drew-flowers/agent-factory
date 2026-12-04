#!/usr/bin/env bash
# Given the lock tag acceptance/5 on origin, which the clone never fetched, lock-tests.sh with no amendment open
# exits 1, pushes nothing and posts no comment: another session locked the issue. A branch acceptance/5 on origin
# isn't a lock: with only that, lock-tests.sh locks.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
git -C "$ORIGIN" tag acceptance/5 "$(git -C "$ORIGIN" rev-parse refs/heads/main)" || fail "setup: tag"
git -C "$WORK" rev-parse -q --verify refs/tags/acceptance/5 >/dev/null && fail "setup: the clone has the tag"
refs() { git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)'; }
before="$(refs)"
fx_write_test 5 'exit 0'
fx_lock
expect_status 1
expect_output "already locked"
[ "$(refs)" = "$before" ] || fail "lock-tests.sh pushed: $(refs)"
[ -z "$(fx_comments 5)" ] || fail "lock-tests.sh commented: $(fx_comments 5)"

git -C "$ORIGIN" tag -d acceptance/5 >/dev/null || fail "setup: tag -d"
fx_branch acceptance/5 main
fx_lock
expect_status 0
expect_line "locked: acceptance/5"
exit 0
