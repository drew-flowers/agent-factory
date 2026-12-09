#!/usr/bin/env bash
# #61: Given one of these, then lock-tests.sh refuses as it does today, with exit 1 and no comment:
# a branch that isn't issue-<N>-..., no changes to the tests, --amend with no lock, --amend twice without a
# relock, and two amendments already.
# "No comment": the run posts no comment on any issue. The locks here are tags made by hand, which count.
source "$(dirname "$0")/../lib/factory.sh"
# run_case <name> <setup...>: in a fresh repo with issue 5, run the setup, then check the last fx_lock.
posts() { jq -s '[.[] | select(.method == "POST" and (.path | test("/comments$")))] | length' "$FAKE_GH_LOG" 2>/dev/null || echo 0; }
hand_tag() { git -C "$ORIGIN" tag "$1" "$(git -C "$ORIGIN" rev-parse refs/heads/main)" || fail "setup: tag $1"; }

case_of() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_state '.issues["5"] = {number: 5, title: "Issue 5", body: "", state: "open", labels: [], milestone: null}'
    case "$1" in
      not-issue-branch)
        g fetch -q origin; g switch -q -c change-for-5 origin/main
        fx_write_test 5 'exit 0'
        before="$(posts)"; fx_lock ;;
      no-changes)
        fx_issue_branch 5; fx_write_test 5 'exit 0'; fx_commit_here "Add a test by hand"
        before="$(posts)"; fx_lock ;;
      amend-not-locked)
        fx_issue_branch 5; fx_write_test 5 'exit 0'
        before="$(posts)"; fx_lock --amend "the test is wrong" ;;
      amend-twice)
        fx_issue_branch 5; hand_tag acceptance/5
        fx_lock --amend "the test is wrong"; expect_status 0
        before="$(posts)"; fx_lock --amend "the test is still wrong" ;;
      amend-limit)
        fx_issue_branch 5; hand_tag acceptance/5; hand_tag acceptance/5.1; hand_tag acceptance/5.2
        before="$(posts)"; fx_lock --amend "amendment 3" ;;
    esac
    expect_status 1
    [ "$(posts)" = "$before" ] || fail "lock-tests.sh posted a comment"
  ) || { echo "in the case $1" >&2; exit 1; }
}
for c in not-issue-branch no-changes amend-not-locked amend-twice amend-limit; do case_of "$c"; done
exit 0
