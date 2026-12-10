#!/usr/bin/env bash
# #120, #126: Given a lock tag on origin, when the gate runs, then the tag counts as a lock, whether the clone has it
# or not, and the gate reads it from origin again on each run:
# - A lock tag on origin that the clone doesn't have counts as a lock (#120).
# - Once a lock tag that counted in one run is deleted from origin, and the gate runs again in the same clone, the
#   tag doesn't count (#120).
# - An amendment tag acceptance/<N>.1 on origin that is an annotated tag of a commit isn't a reason to refuse
#   (#126). The PR is otherwise ready, with its tests at the amendment's, so the gate would merge it. The tag of a
#   commit is also tried one tag deeper: an annotated tag of an annotated tag of the commit.
# "The clone" is the clone where the gate runs. "A lock tag" is acceptance/<N>, or acceptance/<N>.<k> for an
# amendment. AUTO_MERGE is on, and the gate runs with --dry-run, so a run leaves the PR open. The rule: the gate
# fetches the lock tags from origin each time it runs, and keeps none from an earlier run.
# Each case builds its PR from the saved fixture "branch": a repo with AUTO_MERGE on and the clone on
# issue-5-change. The case of a plain first lock that the clone doesn't have goes on to delete it, as the case of
# a first lock that the clone never had did: the two built the same PR and checked the same first run. The case
# of a plain amendment that the clone doesn't have, with the PR at the amendment, goes on in the same way.
source "$(dirname "$0")/../lib/factory.sh"

# clone_lacks <tag>: origin has the tag, and the clone doesn't.
clone_lacks() {
  [ -n "$(fx_tag "$1")" ] || fail "setup: origin has no tag $1"
  git -C "$WORK" rev-parse -q --verify "refs/tags/$1" >/dev/null && fail "setup: the clone has the tag $1"
  return 0
}

# lock_on_origin <kind> <tag>: tag the clone's HEAD as <tag> on origin only. A plain tag is made on origin
# alone, as the lock workflow does. An annotated one is pushed, and then deleted from the clone.
lock_on_origin() {
  if [ "$1" = plain ]; then
    git -C "$WORK" push -q origin "HEAD:refs/tags/$2" 2>/dev/null || fail "setup: push $2"
  else
    g tag -a "$2" -m "$2"; g push -q origin "refs/tags/$2"; g tag -d "$2"
  fi
}

# delete_on_origin <tag>: delete the tag from origin, and from nowhere else.
delete_on_origin() {
  git -C "$ORIGIN" update-ref -d "refs/tags/$1" || fail "setup: delete $1 from origin"
  [ -z "$(fx_tag "$1")" ] || fail "setup: origin still has the tag $1"
}

# counted: the run found no fault with the lock, and the PR would merge.
counted() {
  grep -E "$LOCK_LINES" "$OUT" >/dev/null && fail "the lock on origin didn't count"
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
}

# deleted_first_lock: delete acceptance/5 from origin. Two more runs say that no acceptance tests are locked.
deleted_first_lock() {
  delete_on_origin acceptance/5
  fx_gate 9 --dry-run
  expect_status 1
  expect_line "GATE: NOT READY"
  expect_line "- no acceptance tests locked (acceptance/5 is missing)"
  fx_gate 9 --dry-run
  expect_status 1
  expect_line "- no acceptance tests locked (acceptance/5 is missing)"
}

# deleted_amendment: delete acceptance/5.1 from origin. The PR's test is the amended version, so without the
# amendment it is a changed locked test.
deleted_amendment() {
  delete_on_origin acceptance/5.1
  fx_gate 9 --dry-run
  expect_status 1
  expect_line "GATE: NOT READY"
  expect_line "- locked test changed: test/acceptance/5.test.sh"
}

fx_repo main on
fx_issue_branch 5
fx_save branch

for kind in plain annotated; do
  # The first lock, acceptance/5: the PR is ready, so it would merge. Without the tag, the gate would say that no
  # acceptance tests are locked.
  ( fx_restore branch
    fx_write_test 5 'exit 0'
    fx_commit_here "Add acceptance tests for #5"
    lock_on_origin "$kind" acceptance/5
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    clone_lacks acceptance/5
    fx_gate 9 --dry-run
    counted
    [ "$kind" = annotated ] || deleted_first_lock
  ) || { echo "case: a $kind tag acceptance/5 that the clone doesn't have" >&2; exit 1; }

  # An amendment, acceptance/5.1: the clone has acceptance/5 only. The PR's test is the first lock's version, so
  # against the amendment it is a changed locked test.
  ( fx_restore branch
    fx_write_test 5 'exit 0 # first lock'
    fx_commit_here "Add acceptance tests for #5"
    fx_lock_ref tag acceptance/5
    g switch -q -c amendment
    fx_write_test 5 'exit 0 # amended'
    fx_commit_here "Amend acceptance tests for #5"
    lock_on_origin "$kind" acceptance/5.1
    g switch -q "$BRANCH"
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    clone_lacks acceptance/5.1
    fx_gate 9 --dry-run
    expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
  ) || { echo "case: a $kind tag acceptance/5.1 that the clone doesn't have, PR at the first lock" >&2; exit 1; }

  # The same amendment, and the PR's test is the amended version: the PR would merge.
  ( fx_restore branch
    fx_write_test 5 'exit 0 # first lock'
    fx_commit_here "Add acceptance tests for #5"
    fx_lock_ref tag acceptance/5
    fx_write_test 5 'exit 0 # amended'
    fx_commit_here "Amend acceptance tests for #5"
    lock_on_origin "$kind" acceptance/5.1
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    clone_lacks acceptance/5.1
    fx_gate 9 --dry-run
    counted
    [ "$kind" = annotated ] || deleted_amendment
  ) || { echo "case: a $kind tag acceptance/5.1 that the clone doesn't have, PR at the amendment" >&2; exit 1; }
done

# The first lock, acceptance/5, which the clone has, as a clone that made or fetched it does, is deleted from origin.
( fx_restore branch
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_gate 9 --dry-run
  counted
  deleted_first_lock
) || { echo "case: acceptance/5 deleted from origin, and the clone has the tag" >&2; exit 1; }

# The amendment acceptance/5.1, which the clone has, is deleted from origin.
( fx_restore branch
  fx_write_test 5 'exit 0 # first lock'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  fx_write_test 5 'exit 0 # amended'
  fx_commit_here "Amend acceptance tests for #5"
  fx_lock_ref tag acceptance/5.1
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_gate 9 --dry-run
  counted
  deleted_amendment
) || { echo "case: acceptance/5.1 deleted from origin, and the clone has the tag" >&2; exit 1; }

# A third amendment that the clone doesn't have counts too: the gate refuses the PR for it.
( fx_restore branch
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  for k in 1 2; do fx_amend 5 "$k" "exit 0 # amendment $k"; done
  fx_write_test 5 'exit 0 # amendment 3'
  fx_commit_here "Amend acceptance tests for #5"
  lock_on_origin plain acceptance/5.3
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  clone_lacks acceptance/5.3
  fx_gate 9 --dry-run
  expect_one_refusal "- acceptance tests amended more than twice: escalate"
) || { echo "case: a third amendment that the clone doesn't have" >&2; exit 1; }

# A third amendment, made on origin once the PR is open, makes the gate refuse. Once it is deleted from origin,
# the gate doesn't count it, and the PR would merge: its test is the second amendment's version.
( fx_restore branch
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

# #126: the amendment acceptance/5.1 is an annotated tag on origin of the PR's commit that amends the test, made
# on origin, 1 or 2 tags deep. The clone is at the base or on the PR's branch when the gate runs.
( fx_restore branch
  fx_write_test 5 'exit 0 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  fx_write_test 5 'exit 0 # amended'
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  g push -q -u origin "$BRANCH"
  fx_save pushed
) || { echo "case: #126: setup" >&2; exit 1; }
for depth in 1 2; do
  for where in base branch; do
    ( fx_restore pushed
      target="$(git -C "$WORK" rev-parse HEAD)"
      if [ "$depth" = 2 ]; then
        git -C "$ORIGIN" tag -a inner-5.1 -m inner "$target" || fail "setup: inner tag"
        target="$(git -C "$ORIGIN" rev-parse refs/tags/inner-5.1)"
      fi
      git -C "$ORIGIN" -c advice.nestedTag=false tag -a acceptance/5.1 -m acceptance/5.1 "$target" \
        || fail "setup: tag -a acceptance/5.1"
      [ "$(git -C "$ORIGIN" cat-file -t refs/tags/acceptance/5.1)" = tag ] || fail "setup: acceptance/5.1 isn't annotated"
      [ -n "$(fx_tag acceptance/5.1)" ] || fail "setup: acceptance/5.1 doesn't lead to a commit"
      fx_pr_open 5 9
      [ "$where" = base ] || g switch -q "$BRANCH"
      fx_gate 9 --dry-run
      grep -E "^- .*acceptance/5\.1" "$OUT" >/dev/null && fail "the gate gave acceptance/5.1 as a reason"
      expect_status 0
      expect_line "GATE: WOULD MERGE into main"
    ) || { echo "case: acceptance/5.1 an annotated tag $depth deep of a commit, clone at the $where" >&2; exit 1; }
  done
done
exit 0
