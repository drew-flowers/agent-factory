#!/usr/bin/env bash
# #32: Given a branch that isn't issue-<N>-..., when lock-tests.sh runs, then it exits 1, makes no commit and
# pushes nothing. The branch has a new acceptance test, so the script has something to lock.
# It says why: its output names the issue-<N> form, so the exit isn't some other error.
# #32: Given no changes to the tests in ACCEPTANCE_DIR, when lock-tests.sh runs, then it exits 1 and makes no
# commit. The issue branch has a committed acceptance test and a change outside ACCEPTANCE_DIR.
# It says why: its output says there are no changes, so the exit isn't some other error.
# #61: Given one of these, then lock-tests.sh refuses as it does today, with exit 1 and no comment:
# a branch that isn't issue-<N>-..., no changes to the tests, --amend with no lock, --amend twice without a
# relock, and two amendments already.
# "No comment": the run posts no comment on any issue. The locks here are tags made by hand, which count.
# #83: Given a refusal from before this change, such as no changes to the tests or a branch that isn't
# issue-<N>-..., then lock-tests.sh refuses without running the check.
# Also: tests already locked, with no --amend. "Refuses": exit 1. The check would pass, so only the refusal
# stops the lock.
# Each case starts from one saved repo: for #32, with no issue on the fake GitHub; for #61, with open issue 5;
# for #83, with open issue 5 and the fake check in tests mode on main.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/83-fake-check.sh"
fx_repo main on
fx_save plain
fx_state '.issues["5"] = {number: 5, title: "Issue 5", body: "", state: "open", labels: [], milestone: null}'
fx_save issue
fake_check tests
fx_save checked

hand_tag() { git -C "$ORIGIN" tag "$1" "$(git -C "$ORIGIN" rev-parse refs/heads/main)" || fail "setup: tag $1"; }

( fx_restore plain
  g fetch -q origin
  g switch -q -c change-for-5 origin/main
  fx_write_test 5 'exit 0'
  before="$(git -C "$WORK" rev-parse HEAD)"
  refs_before="$(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)')"
  fx_lock
  expect_status 1
  grep -qF "issue-<N>" "$OUT" || fail "lock-tests.sh doesn't say the branch must be issue-<N>-..."
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "lock-tests.sh made a commit"
  [ "$(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)')" = "$refs_before" ] || fail "lock-tests.sh pushed"
) || { echo "in the #32 case not-issue-branch" >&2; exit 1; }

( fx_restore plain
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add a test by hand"
  echo "a change" > "$WORK/change-5.txt"
  before="$(git -C "$WORK" rev-parse HEAD)"
  fx_lock
  expect_status 1
  grep -qi "no changes" "$OUT" || fail "lock-tests.sh doesn't say there are no changes to the tests"
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "lock-tests.sh made a commit"
) || { echo "in the #32 case no-changes" >&2; exit 1; }

# no_comment <case>: in the repo with issue 5, set up <case>, then see that the last fx_lock refused and posted no
# comment.
no_comment() {
  ( fx_restore issue
    case "$1" in
      not-issue-branch)
        g fetch -q origin; g switch -q -c change-for-5 origin/main
        fx_write_test 5 'exit 0'
        before="$(comment_posts)"; fx_lock ;;
      no-changes)
        fx_issue_branch 5; fx_write_test 5 'exit 0'; fx_commit_here "Add a test by hand"
        before="$(comment_posts)"; fx_lock ;;
      amend-not-locked)
        fx_issue_branch 5; fx_write_test 5 'exit 0'
        before="$(comment_posts)"; fx_lock --amend "the test is wrong" ;;
      amend-twice)
        fx_issue_branch 5; hand_tag acceptance/5
        fx_lock --amend "the test is wrong"; expect_status 0
        before="$(comment_posts)"; fx_lock --amend "the test is still wrong" ;;
      amend-limit)
        fx_issue_branch 5; hand_tag acceptance/5; hand_tag acceptance/5.1; hand_tag acceptance/5.2
        before="$(comment_posts)"; fx_lock --amend "amendment 3" ;;
    esac
    expect_status 1
    [ "$(comment_posts)" = "$before" ] || fail "lock-tests.sh posted a comment"
  ) || { echo "in the #61 case $1" >&2; exit 1; }
}
for c in not-issue-branch no-changes amend-not-locked amend-twice amend-limit; do no_comment "$c"; done

# no_check <case>: in the repo with the fake check, set up <case>, then see that fx_lock refused and didn't run
# the check.
no_check() {
  ( fx_restore checked
    case "$1" in
      not-issue-branch)
        g fetch -q origin; g switch -q -c change-for-5 origin/main
        fx_write_test 5 'exit 0' ;;
      no-changes)
        fx_issue_branch 5; fx_write_test 5 'exit 0'; fx_commit_here "Add a test by hand" ;;
      already-locked)
        fx_issue_branch 5; fx_write_test 5 'exit 0'; fx_lock; expect_status 0
        fx_write_test 5 'echo changed; exit 0' ;;
    esac
    runs="$(check_runs_count)"
    fx_lock
    expect_status 1
    [ "$(check_runs_count)" = "$runs" ] || fail "lock-tests.sh ran the check before refusing"
  ) || { echo "in the #83 case $1" >&2; exit 1; }
}
for c in not-issue-branch no-changes already-locked; do no_check "$c"; done
exit 0
