#!/usr/bin/env bash
# lock-tests.sh locks and relocks in a shallow, single-branch clone, which has no remote-tracking ref for the
# issue branch. Origin refuses tags, as a cloud session's proxy does. After each step, the issue branch tracks
# itself on origin, so a plain push moves the issue branch and not the lock.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_reject_tags
url="file://$(cd "$ORIGIN" && { pwd -W 2>/dev/null || pwd; })"
WORK="$FX/shallow"
git clone -q --depth 1 --single-branch --branch main "$url" "$WORK" 2>/dev/null || fail "git clone --depth 1"
[ "$(git -C "$WORK" rev-parse --is-shallow-repository)" = true ] || fail "the clone isn't shallow"
g switch -q -c issue-5-change
BRANCH=issue-5-change
check_push() { # <lock branch>
  local lock_before
  lock_before="$(git -C "$ORIGIN" rev-parse "refs/heads/$1")"
  echo "change $RANDOM" >> "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  git -C "$WORK" push -q 2>"$OUT" || fail "git push failed: $(cat "$OUT")"
  [ "$(git -C "$ORIGIN" rev-parse "refs/heads/$BRANCH")" = "$(git -C "$WORK" rev-parse HEAD)" ] \
    || fail "git push didn't move origin's $BRANCH"
  [ "$(git -C "$ORIGIN" rev-parse "refs/heads/$1")" = "$lock_before" ] || fail "git push moved $1"
}
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
check_push acceptance/5
fx_lock --amend "the test leaks a temporary folder"
expect_status 0
fx_write_test 5 'exit 0 # fixed'
fx_lock
expect_status 0
[ ! -e "$(git -C "$WORK" rev-parse --git-path factory-amend-5)" ] || fail "the relock left the tests unlocked"
check_push acceptance/5.1
