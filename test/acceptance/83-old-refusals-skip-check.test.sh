#!/usr/bin/env bash
# #83: Given a refusal from before this change, such as no changes to the tests or a branch that isn't
# issue-<N>-..., then lock-tests.sh refuses without running the check.
# Also: tests already locked, with no --amend. "Refuses": exit 1. The check would pass, so only the refusal
# stops the lock.
source "$(dirname "$0")/../lib/factory.sh"
case_of() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/83-fake-check.sh"
    fx_repo main on
    fake_check tests
    fx_state '.issues["5"] = {number: 5, title: "Issue 5", body: "", state: "open", labels: [], milestone: null}'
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
  ) || { echo "in the case $1" >&2; exit 1; }
}
for c in not-issue-branch no-changes already-locked; do case_of "$c"; done
exit 0
