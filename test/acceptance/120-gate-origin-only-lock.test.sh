#!/usr/bin/env bash
# #120: Given a lock tag on origin that the clone doesn't have, when the gate runs, then the tag counts as a
# lock.
# "The clone" is the clone where the gate runs. "A lock tag" is acceptance/<N>, or acceptance/<N>.<k> for an
# amendment. AUTO_MERGE is on. The rule: the gate fetches the lock tags from origin each time it runs.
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

for kind in plain annotated; do
  # The first lock, acceptance/5: the PR is ready, so it would merge. Without the tag, the gate would say
  # that no acceptance tests are locked.
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    fx_write_test 5 'exit 0'
    fx_commit_here "Add acceptance tests for #5"
    lock_on_origin "$kind" acceptance/5
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    clone_lacks acceptance/5
    fx_gate 9 --dry-run
    grep -E "$LOCK_LINES" "$OUT" >/dev/null && fail "the tag on origin didn't count as a lock"
    expect_status 0
    expect_line "GATE: WOULD MERGE into main"
  ) || { echo "case: a $kind tag acceptance/5 that the clone doesn't have" >&2; exit 1; }

  # An amendment, acceptance/5.1: the clone has acceptance/5 only. The PR's test is the first lock's version,
  # so against the amendment it is a changed locked test.
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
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
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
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
    grep -E "$LOCK_LINES" "$OUT" >/dev/null && fail "the amendment on origin didn't count as a lock"
    expect_status 0
    expect_line "GATE: WOULD MERGE into main"
  ) || { echo "case: a $kind tag acceptance/5.1 that the clone doesn't have, PR at the amendment" >&2; exit 1; }
done

# A third amendment that the clone doesn't have counts too: the gate refuses the PR for it.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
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
exit 0
