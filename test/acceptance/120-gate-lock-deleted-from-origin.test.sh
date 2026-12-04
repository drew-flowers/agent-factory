#!/usr/bin/env bash
# #120: Given a lock tag that counted in one run of the gate, when someone deletes it from origin and the gate
# runs again in the same clone, then the tag doesn't count.
# "A lock tag" is acceptance/<N>, or acceptance/<N>.<k> for an amendment. AUTO_MERGE is on, and the gate runs
# with --dry-run, so the first run leaves the PR open. The rule: the gate reads the lock tags from origin each
# time it runs, and keeps none from an earlier run.
source "$(dirname "$0")/../lib/factory.sh"

# delete_on_origin <tag>: delete the tag from origin, and from nowhere else.
delete_on_origin() {
  git -C "$ORIGIN" update-ref -d "refs/tags/$1" || fail "setup: delete $1 from origin"
  [ -z "$(fx_tag "$1")" ] || fail "setup: origin still has the tag $1"
}

# counted: the first run found no fault with the lock, and the PR would merge.
counted() {
  grep -E "$LOCK_LINES" "$OUT" >/dev/null && fail "the first run: the lock on origin didn't count"
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
}

# The first lock, acceptance/5. The clone has the tag too, as a clone that made or fetched it does, or it never
# had it.
for clone in "has the tag" "never had the tag"; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    fx_write_test 5 'exit 0'
    fx_commit_here "Add acceptance tests for #5"
    if [ "$clone" = "has the tag" ]; then
      fx_lock_ref tag acceptance/5
    else
      git -C "$WORK" push -q origin "HEAD:refs/tags/acceptance/5" 2>/dev/null || fail "setup: push acceptance/5"
    fi
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    fx_gate 9 --dry-run
    counted
    delete_on_origin acceptance/5
    fx_gate 9 --dry-run
    expect_status 1
    expect_line "GATE: NOT READY"
    expect_line "- no acceptance tests locked (acceptance/5 is missing)"
    # And a third run says the same.
    fx_gate 9 --dry-run
    expect_status 1
    expect_line "- no acceptance tests locked (acceptance/5 is missing)"
  ) || { echo "case: acceptance/5 deleted from origin, and the clone $clone" >&2; exit 1; }
done

# An amendment, acceptance/5.1. The PR's test is the amended version, so without the amendment it is a changed
# locked test.
for clone in "has the tag" "never had the tag"; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    fx_write_test 5 'exit 0 # first lock'
    fx_commit_here "Add acceptance tests for #5"
    fx_lock_ref tag acceptance/5
    fx_write_test 5 'exit 0 # amended'
    fx_commit_here "Amend acceptance tests for #5"
    if [ "$clone" = "has the tag" ]; then
      fx_lock_ref tag acceptance/5.1
    else
      git -C "$WORK" push -q origin "HEAD:refs/tags/acceptance/5.1" 2>/dev/null || fail "setup: push acceptance/5.1"
    fi
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    fx_gate 9 --dry-run
    counted
    delete_on_origin acceptance/5.1
    fx_gate 9 --dry-run
    expect_status 1
    expect_line "GATE: NOT READY"
    expect_line "- locked test changed: test/acceptance/5.test.sh"
  ) || { echo "case: acceptance/5.1 deleted from origin, and the clone $clone" >&2; exit 1; }
done

# A third amendment, made on origin once the PR is open, makes the gate refuse. Once it is deleted from origin,
# the gate doesn't count it, and the PR would merge: its test is the second amendment's version.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  for k in 1 2; do fx_amend 5 "$k" "exit 0 # amendment $k"; done
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  git -C "$WORK" push -q origin "$HEAD_SHA:refs/tags/acceptance/5.3" 2>/dev/null || fail "setup: push acceptance/5.3"
  fx_gate 9 --dry-run
  expect_status 1
  expect_line "GATE: NOT READY"
  expect_line "- acceptance tests amended more than twice: escalate"
  delete_on_origin acceptance/5.3
  fx_gate 9 --dry-run
  grep -E "$LOCK_LINES" "$OUT" >/dev/null && fail "the deleted third amendment still counts"
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
) || { echo "case: a third amendment deleted from origin" >&2; exit 1; }
exit 0
