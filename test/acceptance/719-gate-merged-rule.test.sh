#!/usr/bin/env bash
# #719, criterion 9: on a merged PR, the gate flags the rule of the newest comment with a verdict.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/719-lib.sh"
ur_repo
fx_verdicts 9 "factory-verdict: fail 0123456789012345678901234567890123456789 acceptance/5"$'\n'"$RULE_ONE" \
  "factory-verdict: pass $HEAD_SHA acceptance/5"$'\n'"$RULE_TWO" "A later note."$'\n'"$RULE_ONE"
fx_state '.pulls["9"].merged = true | .pulls["9"].state = "closed"'
fx_gate 9
expect_status 0
expect_line "GATE: ALREADY MERGED"
ur_expect_flags "$FLAG_TWO"
exit 0
