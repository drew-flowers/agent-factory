#!/usr/bin/env bash
# #28: Given an otherwise ready PR for issue 5, when the gate runs with --dry-run, then it judges the PR's
# acceptance tests against the issue's locks:
# - No lock branch or tag: it exits 1 and gives one reason, "- no acceptance tests locked (acceptance/5 is missing)".
# - A lock acceptance/5 whose commit adds no acceptance test, and a PR that changes none: it exits 1 and gives one
#   reason, "- acceptance/5 adds no acceptance tests".
# - A PR that changes the test that acceptance/5 locks: it exits 1 and gives one reason,
#   "- locked test changed: test/acceptance/5.test.sh".
# - A PR that adds an acceptance test after the lock: it exits 1 and gives one reason,
#   "- changes an acceptance test it doesn't own: test/acceptance/6.test.sh".
# - A PR whose test equals the first lock, acceptance/5, and differs from the latest amendment, acceptance/5.1: it
#   prints "- locked test changed: test/acceptance/5.test.sh".
# - A PR whose test equals the latest amendment, acceptance/5.1, and differs from the first lock: it prints no
#   "locked test changed" line, and exits 0.
# - Amendments acceptance/5.1, .2 and .3, and a PR whose test equals the latest: it exits 1 and gives one reason,
#   "- acceptance tests amended more than twice: escalate".
# Each case starts from one of two saved fixtures: "branch", a repo with AUTO_MERGE on and the clone on
# issue-5-change, and "amended", that branch with the first lock 'exit 0 # first lock' and the amendment
# acceptance/5.1 'exit 0 # amendment 1'.
source "$(dirname "$0")/../lib/factory.sh"

fx_repo main on
fx_issue_branch 5
fx_save branch
fx_write_test 5 'exit 0 # first lock'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
fx_amend 5 1 'exit 0 # amendment 1'
fx_save amended

# implement_and_gate: commit the code for #5, open PR 9, and run the gate with --dry-run.
implement_and_gate() {
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_gate 9 --dry-run
}

( fx_restore branch
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  implement_and_gate
  expect_one_refusal "- no acceptance tests locked (acceptance/5 is missing)"
) || { echo "case: no lock" >&2; exit 1; }

( fx_restore branch
  echo "notes for #5" > "$WORK/notes-5.txt"
  fx_commit_here "Notes for #5"
  fx_lock_ref branch acceptance/5
  implement_and_gate
  expect_one_refusal "- acceptance/5 adds no acceptance tests"
) || { echo "case: a lock that adds no tests" >&2; exit 1; }

( fx_restore branch
  fx_write_test 5 'exit 0 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref branch acceptance/5
  fx_write_test 5 'exit 0 # weakened'
  implement_and_gate
  expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
) || { echo "case: a changed locked test" >&2; exit 1; }

( fx_restore branch
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref branch acceptance/5
  fx_write_test 6 'exit 0'
  implement_and_gate
  expect_one_refusal "- changes an acceptance test it doesn't own: test/acceptance/6.test.sh"
) || { echo "case: a test that the PR doesn't own" >&2; exit 1; }

( fx_restore amended
  fx_write_test 5 'exit 0 # first lock'
  implement_and_gate
  expect_line "- locked test changed: test/acceptance/5.test.sh"
) || { echo "case: the test equals the first lock" >&2; exit 1; }

( fx_restore amended
  implement_and_gate
  grep -F -- "locked test changed" "$OUT" >/dev/null && fail "the gate printed a locked test changed line"
  expect_status 0
) || { echo "case: the test equals the latest amendment" >&2; exit 1; }

( fx_restore amended
  fx_amend 5 2 'exit 0 # amendment 2'
  fx_amend 5 3 'exit 0 # amendment 3'
  implement_and_gate
  expect_one_refusal "- acceptance tests amended more than twice: escalate"
) || { echo "case: three amendments" >&2; exit 1; }
exit 0
