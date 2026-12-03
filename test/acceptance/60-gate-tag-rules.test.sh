#!/usr/bin/env bash
# #60: Given an issue with the tag acceptance/<N> and amendment tags acceptance/<N>.<k>, when the gate judges its
# PR, then it refuses these, as it does today:
# - a changed locked test
# - a third amendment
# - a lock that adds no tests
# The locks are plain tags, as the lock workflow makes them, pushed with git, not with the test helpers.
# Each case has a branch of the same name that would pass, so the gate must read the tag.
source "$(dirname "$0")/../lib/factory.sh"

tag() { git -C "$WORK" tag "$1" "${2:-HEAD}" && git -C "$WORK" push -q origin "refs/tags/$1" || fail "setup: tag $1"; }

# A changed locked test. The branch acceptance/5 holds the PR's weakened test, the tag the real one.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0 # real'
  fx_commit_here "Add acceptance tests for #5"
  tag acceptance/5
  fx_write_test 5 'exit 0 # weakened'
  fx_commit_here "Weaken the test"
  g push -q origin HEAD:refs/heads/acceptance/5
  fx_pr_open 5 9
  fx_gate 9 --dry-run
  expect_status 1
  expect_line "- locked test changed: test/acceptance/5.test.sh" ) || { echo "case: a changed locked test" >&2; exit 1; }

# A third amendment, as tags. No branches.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  tag acceptance/5
  for k in 1 2 3; do
    fx_write_test 5 "exit 0 # amendment $k"
    fx_commit_here "Amend acceptance tests for #5"
    tag "acceptance/5.$k"
  done
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_gate 9 --dry-run
  expect_status 1
  expect_line "- acceptance tests amended more than twice: escalate" ) || { echo "case: a third amendment" >&2; exit 1; }

# Two amendments as tags are fine, so the count above is of tags, not of anything else.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  tag acceptance/5
  for k in 1 2; do
    fx_write_test 5 "exit 0 # amendment $k"
    fx_commit_here "Amend acceptance tests for #5"
    tag "acceptance/5.$k"
  done
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_gate 9 --dry-run
  grep -qE '^- (acceptance tests amended|locked test changed|no acceptance tests)' "$OUT" \
    && fail "two amendment tags: $(grep -E '^- ' "$OUT")"
  true ) || { echo "case: two amendments" >&2; exit 1; }

# A lock that adds no tests: the tag is at a commit that changes no file in ACCEPTANCE_DIR. The branch
# acceptance/5 is at the commit that adds them.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  g push -q origin HEAD:refs/heads/acceptance/5
  echo "notes" > "$WORK/notes.txt"
  fx_commit_here "Add notes"
  tag acceptance/5
  fx_pr_open 5 9
  fx_gate 9 --dry-run
  expect_status 1
  expect_line "- acceptance/5 adds no acceptance tests" ) || { echo "case: a lock that adds no tests" >&2; exit 1; }
exit 0
