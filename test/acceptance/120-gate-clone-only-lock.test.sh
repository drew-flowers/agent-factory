#!/usr/bin/env bash
# #120: Given a lock tag that only the clone has, when the gate runs, then the tag doesn't count:
# - A PR whose tag acceptance/<N> only the clone has: the gate exits 1 with
#   "- no acceptance tests locked (acceptance/<N> is missing)".
# - A PR that changed a locked test, and a tag acceptance/<N>.1 at the PR's head that only the clone has: the gate
#   exits 1 with "- locked test changed: <file>".
# - acceptance/<N> on origin at one commit, and a tag of the same name in the clone at another commit with other
#   tests: the gate judges the PR against origin's commit. A PR whose tests are the clone's version gets
#   "- locked test changed: <file>", and a PR whose tests are origin's version would merge.
# "The clone" is the clone where the gate runs. Each PR is otherwise ready and AUTO_MERGE is on, so a gate that
# counted the clone's tag would merge the PR. A tag is a plain one, as "git tag" makes it, or an annotated one, and
# where a case says so, the gate runs with --dry-run and for real. The rule: only a lock tag on origin counts.
# Each PR is built from the saved fixture "branch": a repo with AUTO_MERGE on and the clone on issue-5-change. The
# cases that run the gate twice on the same PR restore that PR's saved fixture before each run.
source "$(dirname "$0")/../lib/factory.sh"

# only_clone_has <tag>: the clone has the tag, and origin doesn't.
only_clone_has() {
  git -C "$WORK" rev-parse -q --verify "refs/tags/$1^{commit}" >/dev/null || fail "setup: the clone has no tag $1"
  [ -z "$(fx_tag "$1")" ] || fail "setup: origin has the tag $1"
}

# clone_tag <kind> <name> [commit]: the clone's own tag <name>, a plain or an annotated one, at <commit> or HEAD.
clone_tag() {
  if [ "$1" = plain ]; then g tag "$2" ${3:+"$3"}; else g tag -a "$2" -m "$2" ${3:+"$3"}; fi
}

# lock_on_origin: tag the clone's HEAD as acceptance/5 on origin only, as the lock workflow does.
lock_on_origin() {
  git -C "$WORK" push -q origin "HEAD:refs/tags/acceptance/5" 2>/dev/null || fail "setup: push acceptance/5"
}

# tags_differ <origin's commit> <clone's commit>: both have acceptance/5, at these two different commits.
tags_differ() {
  [ "$1" != "$2" ] || fail "setup: the two commits are the same"
  [ "$(fx_tag acceptance/5)" = "$1" ] || fail "setup: origin's acceptance/5 isn't at $1"
  [ "$(git -C "$WORK" rev-parse 'refs/tags/acceptance/5^{commit}')" = "$2" ] \
    || fail "setup: the clone's acceptance/5 isn't at $2"
}

fx_repo main on
fx_issue_branch 5
fx_save branch

for kind in plain annotated; do
  # The first lock acceptance/5, which only the clone has.
  ( fx_restore branch
    fx_write_test 5 'exit 0'
    fx_commit_here "Add acceptance tests for #5"
    clone_tag "$kind" acceptance/5
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    git -C "$WORK" rev-parse -q --verify 'refs/tags/acceptance/5^{commit}' >/dev/null \
      || fail "setup: the clone has no tag acceptance/5"
    [ -z "$(git -C "$ORIGIN" tag -l)" ] || fail "setup: origin has a tag"
    fx_save "lock-$kind"
  ) || { echo "case: a $kind tag acceptance/5 that only the clone has: setup" >&2; exit 1; }
  for run in --dry-run ""; do
    ( fx_restore "lock-$kind"
      fx_gate 9 ${run:+"$run"}
      expect_one_refusal "- no acceptance tests locked (acceptance/5 is missing)"
      state_is '.pulls["9"].merged == false'
    ) || { echo "case: a $kind tag acceptance/5 that only the clone has, gate run with '$run'" >&2; exit 1; }
  done

  # A changed locked test, and the amendment acceptance/5.1 at the PR's head, which only the clone has.
  ( fx_restore branch
    fx_write_test 5 'exit 0 # locked'
    fx_commit_here "Add acceptance tests for #5"
    fx_lock_ref tag acceptance/5
    fx_write_test 5 'exit 0 # changed to fit the code'
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    clone_tag "$kind" acceptance/5.1
    fx_pr_open 5 9
    [ "$(git -C "$WORK" rev-parse 'refs/tags/acceptance/5.1^{commit}')" = "$HEAD_SHA" ] \
      || fail "setup: the clone's acceptance/5.1 isn't at the PR's head"
    only_clone_has acceptance/5.1
    fx_save "amendment-$kind"
  ) || { echo "case: a $kind tag acceptance/5.1 that only the clone has: setup" >&2; exit 1; }
  for run in --dry-run ""; do
    ( fx_restore "amendment-$kind"
      fx_gate 9 ${run:+"$run"}
      expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
      state_is '.pulls["9"].merged == false'
    ) || { echo "case: a $kind tag acceptance/5.1 that only the clone has, gate run with '$run'" >&2; exit 1; }
  done

  # The PR's tests are the clone's version: the clone's acceptance/5 is at the PR's commit that changed the test.
  ( fx_restore branch
    fx_write_test 5 'exit 0 # the version on origin'
    fx_commit_here "Add acceptance tests for #5"
    theirs="$(git -C "$WORK" rev-parse HEAD)"
    lock_on_origin
    fx_write_test 5 'exit 0 # the version in the clone'
    fx_commit_here "Change the test"
    ours="$(git -C "$WORK" rev-parse HEAD)"
    clone_tag "$kind" acceptance/5 "$ours"
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    tags_differ "$theirs" "$ours"
    fx_gate 9 --dry-run
    expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
    fx_gate 9
    expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
    state_is '.pulls["9"].merged == false'
  ) || { echo "case: the PR's tests are the clone's version, with a $kind tag in the clone" >&2; exit 1; }

  # The PR's tests are origin's version: the gate finds no fault with the lock, and the PR would merge. The
  # clone's acceptance/5 is at a commit on another branch, which changes the test.
  ( fx_restore branch
    fx_write_test 5 'exit 0 # the version on origin'
    fx_commit_here "Add acceptance tests for #5"
    theirs="$(git -C "$WORK" rev-parse HEAD)"
    lock_on_origin
    g switch -q -c other-tests
    fx_write_test 5 'exit 0 # the version in the clone'
    fx_commit_here "Other tests"
    ours="$(git -C "$WORK" rev-parse HEAD)"
    clone_tag "$kind" acceptance/5 "$ours"
    g switch -q "$BRANCH"
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    tags_differ "$theirs" "$ours"
    fx_gate 9 --dry-run
    grep -E "$LOCK_LINES" "$OUT" >/dev/null && fail "the gate didn't judge the PR against origin's commit"
    expect_status 0
    expect_line "GATE: WOULD MERGE into main"
  ) || { echo "case: the PR's tests are origin's version, with a $kind tag in the clone" >&2; exit 1; }
done

# The clone has an amendment tag of its own too. Origin still has no lock.
( fx_restore branch
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  g tag acceptance/5
  fx_write_test 5 'exit 0 # amended'
  fx_commit_here "Amend acceptance tests for #5"
  g tag acceptance/5.1
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  [ -z "$(git -C "$ORIGIN" tag -l)" ] || fail "setup: origin has a tag"
  fx_gate 9 --dry-run
  expect_one_refusal "- no acceptance tests locked (acceptance/5 is missing)"
) || { echo "case: acceptance/5 and acceptance/5.1 that only the clone has" >&2; exit 1; }

# A second amendment: acceptance/5.1 is on origin, and only the clone has acceptance/5.2, at the PR's head, where
# the test differs from acceptance/5.1.
( fx_restore branch
  fx_write_test 5 'exit 0 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  fx_amend 5 1 'exit 0 # amended'
  fx_write_test 5 'exit 0 # changed to fit the code'
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  g tag acceptance/5.2
  fx_pr_open 5 9
  only_clone_has acceptance/5.2
  fx_gate 9 --dry-run
  expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
) || { echo "case: acceptance/5.1 on origin, and acceptance/5.2 that only the clone has" >&2; exit 1; }
exit 0
