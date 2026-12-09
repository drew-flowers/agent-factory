#!/usr/bin/env bash
# #120: Given a PR that changed a locked test, and a tag acceptance/<N>.1 at the PR's head that only the clone
# has, when the gate runs, then it exits 1 with "- locked test changed: <file>".
# "The clone" is the clone where the gate runs. The PR is otherwise ready and AUTO_MERGE is on, so a gate that
# counted the clone's tag as an amendment would merge the PR. The rule: only a lock tag on origin counts.
source "$(dirname "$0")/../lib/factory.sh"

# only_clone_has <tag>: the clone has the tag, and origin doesn't.
only_clone_has() {
  git -C "$WORK" rev-parse -q --verify "refs/tags/$1^{commit}" >/dev/null || fail "setup: the clone has no tag $1"
  [ -z "$(fx_tag "$1")" ] || fail "setup: origin has the tag $1"
}

# The tag is a plain one, as "git tag" makes it, or an annotated one. The gate runs with --dry-run, and for real.
for kind in plain annotated; do
  for run in --dry-run ""; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      fx_repo main on
      fx_issue_branch 5
      fx_write_test 5 'exit 0 # locked'
      fx_commit_here "Add acceptance tests for #5"
      fx_lock_ref tag acceptance/5
      fx_write_test 5 'exit 0 # changed to fit the code'
      echo "change for #5" > "$WORK/change-5.txt"
      fx_commit_here "Implement #5"
      if [ "$kind" = plain ]; then g tag acceptance/5.1; else g tag -a acceptance/5.1 -m "acceptance/5.1"; fi
      fx_pr_open 5 9
      [ "$(git -C "$WORK" rev-parse 'refs/tags/acceptance/5.1^{commit}')" = "$HEAD_SHA" ] \
        || fail "setup: the clone's acceptance/5.1 isn't at the PR's head"
      only_clone_has acceptance/5.1
      fx_gate 9 ${run:+"$run"}
      expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
      state_is '.pulls["9"].merged == false'
    ) || { echo "case: a $kind tag acceptance/5.1 that only the clone has, gate run with '$run'" >&2; exit 1; }
  done
done

# The same with a second amendment: acceptance/5.1 is on origin, and only the clone has acceptance/5.2, at the
# PR's head, where the test differs from acceptance/5.1.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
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
