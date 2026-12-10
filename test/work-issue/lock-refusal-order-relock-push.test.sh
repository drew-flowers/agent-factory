#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# Two rules of lock-tests.sh that the acceptance tests don't reach:
# - A "factory-lock refused:" reply counts only if it comes after the run's own lock comment. With an older one on
#   the issue and no answer from the workflow, the run warns of the missing tag and exits 0. FACTORY_LOCK_WAIT=0
#   makes the run look for the tag and for a reply once, and not wait.
# - A rerun that asks again for the lock of the branch's first commit, after code commits, pushes the branch when
#   origin lacks it, so the workflow can find the lock commit.
# Each case starts from the saved fixture "branch": a repo with AUTO_MERGE on, a lock workflow that gives no
# answer, and the clone on issue-5-change.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
export FAKE_GH_ACTIONS=""
fx_issue_branch 5
fx_save branch

( fx_restore branch
  printf 'factory-lock refused: an earlier commit\n' | gh api repos/o/r/issues/5/comments -F body=@- >/dev/null \
    || fail "setup: can't post the refusal"
  fx_write_test 5 'exit 0'
  FACTORY_LOCK_WAIT=0 fx_lock
  expect_status 0
  grep -i warn "$OUT" | grep -qF acceptance/5 || fail "no warning that names acceptance/5"
) || { echo "with a refusal from before the lock comment" >&2; exit 1; }

( fx_restore branch
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  lock="$(git -C "$WORK" rev-parse HEAD)"
  echo "code" > "$WORK/a.txt"
  fx_commit_here "Code: a"
  [ -z "$(git -C "$ORIGIN" branch --list "$BRANCH")" ] || fail "setup: the branch is on origin"
  FACTORY_LOCK_WAIT=0 fx_lock
  expect_status 0
  git -C "$ORIGIN" merge-base --is-ancestor "$lock" "refs/heads/$BRANCH" 2>/dev/null \
    || fail "origin's $BRANCH lacks the lock commit"
  fx_comments 5 | jq -r 'split("\n")[0]' | grep -qxF "factory-lock: $lock" || fail "no factory-lock: $lock on issue 5"
) || { echo "in a relock after code, with the branch not on origin" >&2; exit 1; }
exit 0
