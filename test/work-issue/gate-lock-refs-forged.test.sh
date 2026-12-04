#!/usr/bin/env bash
# The gate keeps origin's lock tags in refs of its own, under refs/factory/locks/ (#120). A ref that someone
# writes there by hand isn't a lock: each run makes those refs the same as origin's tags. Each PR is otherwise
# ready and AUTO_MERGE is on, so a gate that counted the forged ref would merge the PR.
source "$(dirname "$0")/../lib/factory.sh"

forge() { g update-ref "refs/factory/locks/$1" "$2"; }

# A forged amendment at the PR's head, where the locked test is changed.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  fx_write_test 5 'exit 0 # changed to fit the code'
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  forge acceptance/5.1 "$HEAD_SHA"
  fx_gate 9 --dry-run
  expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
) || { echo "case: a forged amendment" >&2; exit 1; }

# A forged first lock, with no lock on origin.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  forge acceptance/5 HEAD
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_gate 9 --dry-run
  expect_one_refusal "- no acceptance tests locked (acceptance/5 is missing)"
) || { echo "case: a forged first lock" >&2; exit 1; }

# A forged first lock at a later commit than origin's, which changes the test. The gate had run before, so its
# ref for the lock existed.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_gate 9 --dry-run
  expect_status 0
  g switch -q "$BRANCH"
  fx_write_test 5 'exit 0 # changed to fit the code'
  fx_commit_here "Change the test"
  fx_pr_open 5 9
  forge acceptance/5 "$HEAD_SHA"
  fx_gate 9 --dry-run
  expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
) || { echo "case: a forged first lock at a later commit" >&2; exit 1; }
exit 0
