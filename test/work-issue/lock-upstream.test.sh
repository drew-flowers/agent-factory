#!/usr/bin/env bash
# After lock-tests.sh locks or relocks, the issue branch tracks itself on origin, not a lock.
# So a plain `git push` of the implementation moves the issue branch and leaves the lock where it is, with
# git's default push.default and with push.default=upstream.
source "$(dirname "$0")/../lib/factory.sh"
check_push() { # <lock tag> [push.default]
  local lock_before
  lock_before="$(git -C "$ORIGIN" rev-parse -q --verify "refs/tags/$1")" || fail "origin has no tag $1"
  echo "change $RANDOM" >> "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  git -C "$WORK" ${2:+-c push.default="$2"} push -q 2>"$OUT" || fail "git push failed: $(cat "$OUT")"
  [ "$(git -C "$ORIGIN" rev-parse "refs/heads/$BRANCH")" = "$(git -C "$WORK" rev-parse HEAD)" ] \
    || fail "git push didn't move origin's $BRANCH"
  [ "$(git -C "$ORIGIN" rev-parse "refs/tags/$1")" = "$lock_before" ] || fail "git push moved $1"
}
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
[ "$(git -C "$WORK" rev-parse --abbrev-ref '@{upstream}')" = "origin/$BRANCH" ] || fail "the issue branch tracks $(git -C "$WORK" rev-parse --abbrev-ref '@{upstream}')"
check_push acceptance/5
check_push acceptance/5 upstream
fx_lock --amend "the test leaks a temporary folder"
expect_status 0
fx_write_test 5 'exit 0 # fixed'
fx_lock
expect_status 0
check_push acceptance/5.1
check_push acceptance/5.1 upstream
