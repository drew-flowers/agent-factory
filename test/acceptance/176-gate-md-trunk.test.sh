#!/usr/bin/env bash
# #176: Given DOCS_DIR=docs and a passing risk:low PR into the trunk, with AUTO_MERGE=on, that adds notes.md, then
# the gate doesn't merge, and gives the same reason as for the PR into a milestone branch, as its only reason.
source "$(dirname "$0")/../lib/factory.sh"
SAME="$FX/milestone-reason"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/176-lib.sh"
  md_repo on docs
  md_pr milestone-2 add notes.md
  fx_gate 9
  expect_md_flag notes.md
  md_reasons "$FX/flags" | sed 's/[[:space:]]*$//' > "$SAME"
) || { echo "in the case: the PR into milestone-2" >&2; exit 1; }
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/176-lib.sh"
  md_repo on docs
  md_pr main add notes.md
  fx_gate 9
  state_is '.pulls["9"].merged == false'
  expect_one_owner_reason "$(cat "$SAME")"
) || { echo "in the case: the PR into the trunk" >&2; exit 1; }
exit 0
