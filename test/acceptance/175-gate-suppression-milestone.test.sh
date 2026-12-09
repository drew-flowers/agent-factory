#!/usr/bin/env bash
# #175: Given SUPPRESSIONS='shellcheck disable' on the trunk, AUTO_MERGE=on, and a passing risk:low PR into a
# milestone branch that adds the line "# shellcheck disable=SC2086" to a.sh, when the gate runs, then it merges
# and flags the same reason, which names the suppression and a.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/175-lib.sh"
fx_repo main on
fx_suppressions "'shellcheck disable'"
fx_branch milestone-2
fx_pr 5 9 milestone-2
g switch -q "$BRANCH"
printf '%s\n' "$SUP_LINE" > "$WORK/a.sh"
fx_commit_here "Add a.sh"
fx_pr_open 5 9 milestone-2
fx_state '.issues["5"].milestone = {number: 2, title: "Two"}'
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into milestone-2"
state_is '.pulls["9"].merged == true'
state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'
sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" > "$FX/flags"
expect_suppression_reason "$FX/flags"
fx_comments 9 | grep '^"factory-flags:' | grep -i suppression | grep -qF a.sh \
  || fail "the factory-flags: comment doesn't name the suppression and a.sh"
