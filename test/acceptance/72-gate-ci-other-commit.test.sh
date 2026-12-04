#!/usr/bin/env bash
# #72: Given a failed check run on a commit other than the head, then the gate passes this rule.
# The failed run is on the PR's earlier commit and on the base branch's commit. The head's runs passed.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
earlier="$(git -C "$ORIGIN" rev-parse "$HEAD_SHA^")"
basesha="$(git -C "$ORIGIN" rev-parse refs/heads/main)"
for sha in "$earlier" "$basesha"; do
  fx_check_runs "$sha" '[{"name": "check", "status": "completed", "conclusion": "failure"}]'
done
fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"}]'
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
exit 0
