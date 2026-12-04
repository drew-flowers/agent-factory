#!/usr/bin/env bash
# #120: Given acceptance/<N> on origin at one commit, and a tag of the same name in the clone at another commit
# with other tests, when the gate runs, then it judges the PR against origin's commit. A PR whose tests are the
# clone's version gets "- locked test changed: <file>".
# "The clone" is the clone where the gate runs. Each PR is otherwise ready and AUTO_MERGE is on. The rule: the
# gate reads the lock from origin, and a tag that the clone has at another commit doesn't count.
source "$(dirname "$0")/../lib/factory.sh"

# lock_on_origin: tag the clone's HEAD as acceptance/5 on origin only, as the lock workflow does.
lock_on_origin() {
  git -C "$WORK" push -q origin "HEAD:refs/tags/acceptance/5" 2>/dev/null || fail "setup: push acceptance/5"
}

# clone_tag <kind> <commit>: the clone's own acceptance/5, a plain or an annotated tag, at <commit>.
clone_tag() {
  if [ "$1" = plain ]; then g tag acceptance/5 "$2"; else g tag -a acceptance/5 -m "acceptance/5" "$2"; fi
}

# tags_differ <origin's commit> <clone's commit>: both have acceptance/5, at these two different commits.
tags_differ() {
  [ "$1" != "$2" ] || fail "setup: the two commits are the same"
  [ "$(fx_tag acceptance/5)" = "$1" ] || fail "setup: origin's acceptance/5 isn't at $1"
  [ "$(git -C "$WORK" rev-parse 'refs/tags/acceptance/5^{commit}')" = "$2" ] \
    || fail "setup: the clone's acceptance/5 isn't at $2"
}

for kind in plain annotated; do
  # The PR's tests are the clone's version: the clone's tag is at the PR's commit that changed the test.
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    fx_write_test 5 'exit 0 # the version on origin'
    fx_commit_here "Add acceptance tests for #5"
    theirs="$(git -C "$WORK" rev-parse HEAD)"
    lock_on_origin
    fx_write_test 5 'exit 0 # the version in the clone'
    fx_commit_here "Change the test"
    ours="$(git -C "$WORK" rev-parse HEAD)"
    clone_tag "$kind" "$ours"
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
  # clone's tag is at a commit on another branch, which changes the test.
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    fx_write_test 5 'exit 0 # the version on origin'
    fx_commit_here "Add acceptance tests for #5"
    theirs="$(git -C "$WORK" rev-parse HEAD)"
    lock_on_origin
    g switch -q -c other-tests
    fx_write_test 5 'exit 0 # the version in the clone'
    fx_commit_here "Other tests"
    ours="$(git -C "$WORK" rev-parse HEAD)"
    clone_tag "$kind" "$ours"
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
exit 0
