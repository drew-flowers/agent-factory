#!/usr/bin/env bash
# #719, criterion 8: the rule of a verdict that carries over from an earlier head is flagged, with no CR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/719-lib.sh"
ur_repo
old="$HEAD_SHA"
ur_verdict "$RULE_TWO"$'\r'

g switch -q --detach origin/milestone-7
echo "a newer change" > "$WORK/newer.txt"
fx_commit milestone-7 "A newer change on milestone-7"
g switch -q "$BRANCH"
g rebase -q origin/milestone-7
new="$(git -C "$WORK" rev-parse HEAD)"
g push -q -f origin "$BRANCH"
git -C "$ORIGIN" update-ref refs/pull/9/head "$new" || fail "update-ref"
g switch -q --detach origin/main
fx_state --arg sha "$new" '.pulls["9"].head.sha = $sha'

fx_gate 9
ur_expect_merged
expect_output "verdict carried from $old"
ur_expect_flags "$FLAG_TWO"
! grep -q $'\r' "$OUT" || fail "the gate's output holds a CR"
exit 0
