#!/usr/bin/env bash
# #719, criterion 5: into the trunk, a rule line sends the PR to the owner, also with AUTO_MERGE on.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/719-lib.sh"
fx_repo main on
fx_pr 5 9
fx_save ready
fx_gate 9 --dry-run
expect_status 0

ur_verdict "$RULE_TWO"
fx_gate 9
expect_one_owner_reason "- $FLAG_TWO"
state_is '.pulls["9"].merged == false'
exit 0
