#!/usr/bin/env bash
# The gate, run again on a merged PR of a refactor issue, flags that the issue has no lock of its own in the calls
# that are left. With a lock tag of the issue on origin, it doesn't.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main off
fx_branch milestone-2
fx_issue_branch 5 milestone-2
echo "moved" >> "$WORK/README.md"
fx_commit_here "Move code for #5"
fx_pr_open 5 9 milestone-2
fx_state '.issues["5"].labels = [{name: "risk:low"}, {name: "factory:refactor"}]
          | .issues["5"].milestone = {number: 2, title: "Two"}
          | .pulls["9"].merged = true | .pulls["9"].state = "closed"'
fx_save merged
FLAG="- issue #5 is a refactor with no lock of its own"

# merged_case <tag or nothing> yes|no: the merged PR, with <tag> on origin, and whether the gate flags the refactor.
merged_case() {
  fx_restore merged
  [ -z "$1" ] || git -C "$ORIGIN" update-ref "refs/tags/$1" refs/heads/main || fail "setup: tag $1"
  fx_gate 9
  expect_status 0
  expect_line "GATE: ALREADY MERGED"
  if [ "$2" = yes ]; then expect_line "$FLAG"; else ! grep -q 'refactor' "$OUT" || fail "flagged with the tag $1"; fi
}
merged_case "" yes
merged_case acceptance/5 no
exit 0
