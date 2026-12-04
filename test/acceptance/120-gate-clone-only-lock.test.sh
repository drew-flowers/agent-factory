#!/usr/bin/env bash
# #120: Given a PR whose tag acceptance/<N> only the clone has, when the gate runs, then it exits 1 with
# "- no acceptance tests locked (acceptance/<N> is missing)".
# "The clone" is the clone where the gate runs. The PR is otherwise ready and AUTO_MERGE is on, so a gate that
# counted the clone's tag as a lock would merge the PR. The rule: only a lock tag on origin counts.
source "$(dirname "$0")/../lib/factory.sh"

# The tag is a plain one, as "git tag" makes it, or an annotated one. The gate runs with --dry-run, and for real.
for kind in plain annotated; do
  for run in --dry-run ""; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      fx_repo main on
      fx_issue_branch 5
      fx_write_test 5 'exit 0'
      fx_commit_here "Add acceptance tests for #5"
      if [ "$kind" = plain ]; then g tag acceptance/5; else g tag -a acceptance/5 -m "acceptance/5"; fi
      echo "change for #5" > "$WORK/change-5.txt"
      fx_commit_here "Implement #5"
      fx_pr_open 5 9
      git -C "$WORK" rev-parse -q --verify 'refs/tags/acceptance/5^{commit}' >/dev/null \
        || fail "setup: the clone has no tag acceptance/5"
      [ -z "$(git -C "$ORIGIN" tag -l)" ] || fail "setup: origin has a tag"
      fx_gate 9 ${run:+"$run"}
      expect_one_refusal "- no acceptance tests locked (acceptance/5 is missing)"
      state_is '.pulls["9"].merged == false'
    ) || { echo "case: a $kind tag acceptance/5 that only the clone has, gate run with '$run'" >&2; exit 1; }
  done
done

# The clone has an amendment tag of its own too. Origin still has no lock.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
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
exit 0
