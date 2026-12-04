#!/usr/bin/env bash
# The gate reads origin's lock tags from refs of its own (#120). A ref that someone writes among those refs by
# hand isn't a lock, and doesn't hide a lock that origin has. That holds for a plain ref and for a symbolic ref,
# which git fetch doesn't write to and doesn't prune, dangling or not.
# Each case runs the gate to learn where it kept its refs, forges a ref there, then runs the gate again.
# Each PR is otherwise ready and AUTO_MERGE is on, so a gate that counted the forged ref would merge the PR.
source "$(dirname "$0")/../lib/factory.sh"

# forge <kind> <lock name> <ref>: write the gate's ref for <lock name> by hand. plain: a ref at the commit of
# <ref>. symbolic: a symbolic ref to <ref>.
forge() {
  case "$1" in
    plain) g update-ref "$LOCK_REFS/$2" "$3" ;;
    symbolic) g symbolic-ref "$LOCK_REFS/$2" "$3" ;;
    *) fail "forge: no kind $1" ;;
  esac
}

# expect_refused <reason>: a dry run and a real run both refuse PR 9 for that one reason, and nothing merges.
expect_refused() {
  fx_gate 9 --dry-run
  expect_one_refusal "$1"
  fx_gate 9
  expect_one_refusal "$1"
  state_is '.pulls["9"].merged == false'
}

for kind in plain symbolic; do
  # A forged amendment at the PR's head, where the locked test is changed. Origin has no amendment.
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
    fx_gate_lock_refs 9 --dry-run
    expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
    forge "$kind" acceptance/5.1 "refs/remotes/origin/$BRANCH"
    expect_refused "- locked test changed: test/acceptance/5.test.sh"
  ) || { echo "case: a forged amendment, $kind" >&2; exit 1; }

  # A forged first lock at the tests' commit, with no lock on origin.
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    fx_write_test 5 'exit 0'
    fx_commit_here "Add acceptance tests for #5"
    g branch fake-lock HEAD
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    fx_gate_lock_refs 9 --dry-run
    expect_one_refusal "- no acceptance tests locked (acceptance/5 is missing)"
    forge "$kind" acceptance/5 refs/heads/fake-lock
    expect_refused "- no acceptance tests locked (acceptance/5 is missing)"
  ) || { echo "case: a forged first lock, $kind" >&2; exit 1; }

  # A forged first lock at the PR's head, where the locked test is changed, in place of origin's lock.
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
    fx_gate_lock_refs 9 --dry-run
    expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
    forge "$kind" acceptance/5 "refs/remotes/origin/$BRANCH"
    expect_refused "- locked test changed: test/acceptance/5.test.sh"
  ) || { echo "case: a forged first lock in place of origin's, $kind" >&2; exit 1; }
done

# A dangling symbolic ref in place of origin's first lock: the lock still counts, so a good PR merges.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_pr 5 9
  fx_gate_lock_refs 9 --dry-run
  expect_status 0
  forge symbolic acceptance/5 refs/heads/nowhere
  fx_gate 9 --dry-run
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
  fx_gate 9
  expect_status 0
  expect_line "GATE: MERGED into main"
  state_is '.pulls["9"].merged == true'
) || { echo "case: a dangling symbolic ref in place of origin's first lock" >&2; exit 1; }

# A dangling symbolic ref in place of origin's amendment: the amendment still counts. The PR's test is the
# first lock's version, so a gate that didn't see the amendment would merge the PR.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  fx_amend 5 1 'exit 0 # amended'
  fx_write_test 5 'exit 0 # locked'
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_gate_lock_refs 9 --dry-run
  expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
  forge symbolic acceptance/5.1 refs/heads/nowhere
  expect_refused "- locked test changed: test/acceptance/5.test.sh"
) || { echo "case: a dangling symbolic ref in place of origin's amendment" >&2; exit 1; }
exit 0
