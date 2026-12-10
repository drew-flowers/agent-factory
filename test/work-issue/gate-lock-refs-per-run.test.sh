#!/usr/bin/env bash
# The gate fetches origin's lock tags into refs of its own (#120). Each run uses a new folder of refs, so a ref
# that someone left in an earlier run's folder can't be in it, and each run deletes its refs when it exits,
# whether it merges the PR or refuses it.
# Each case starts from the saved fixture "repo", a repo with AUTO_MERGE on.
source "$(dirname "$0")/../lib/factory.sh"

# lock_refs: every ref that the clone has under refs/factory/, but the PR's head.
lock_refs() { git -C "$WORK" for-each-ref --format='%(refname)' refs/factory/ | grep -vx 'refs/factory/pr-9'; }
expect_no_lock_refs() {
  local left
  left="$(lock_refs)"
  [ -z "$left" ] || fail "the gate left refs behind: $left"
}

fx_repo main on
fx_save repo

# A ready PR: a dry run, then a real run that merges.
( fx_restore repo
  fx_pr 5 9
  fx_gate_lock_refs 9 --dry-run
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
  expect_no_lock_refs
  first="$LOCK_REFS"
  fx_gate_lock_refs 9 --dry-run
  expect_status 0
  [ "$LOCK_REFS" != "$first" ] || fail "two runs used the same folder of refs: $first"
  expect_no_lock_refs
  fx_gate_lock_refs 9
  expect_status 0
  expect_line "GATE: MERGED into main"
  [ "$LOCK_REFS" != "$first" ] || fail "a later run used the first run's folder of refs: $first"
  expect_no_lock_refs
) || { echo "case: a ready PR" >&2; exit 1; }

# A refused PR, with an amendment on origin: the locked test is changed.
( fx_restore repo
  fx_issue_branch 5
  fx_write_test 5 'exit 0 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  fx_amend 5 1 'exit 0 # amended'
  fx_write_test 5 'exit 0 # changed to fit the code'
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  for mode in --dry-run ""; do
    # shellcheck disable=SC2086 # no argument for a real run
    fx_gate 9 $mode
    expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
    expect_no_lock_refs
  done
) || { echo "case: a refused PR" >&2; exit 1; }
exit 0
