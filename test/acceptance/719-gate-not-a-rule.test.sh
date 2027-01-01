#!/usr/bin/env bash
# #719, criterion 7: a line that isn't a rule of the verdict comment that the gate uses gives no flag, and the gate
# posts nothing on the open milestone PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/719-lib.sh"
ur_repo
ur_milestone_pr
fx_save open
OLD=0123456789012345678901234567890123456789
current() { printf 'factory-verdict: pass %s acceptance/5' "$HEAD_SHA"; }

# no_rule <case> <comment>...: with these comments on PR 9, the gate merges, with no flag and no post on PR 20.
no_rule() {
  local name="$1"
  shift
  fx_restore open
  fx_verdicts 9 "$@"
  fx_gate 9
  ur_expect_merged
  [ -z "$(ur_flags_comment)" ] && ! grep -qF 'unrequested rule' "$OUT" || fail "case $name: the gate flagged a rule"
  [ "$(ur_count 20)" = 0 ] || fail "case $name: the gate posted on PR 20"
}
# The scene: with a rule line in the verdict comment, the gate does post on PR 20.
fx_restore open
fx_verdicts 9 "$(current)"$'\n'"$RULE_TWO"
fx_gate 9
ur_expect_merged
[ "$(ur_count 20)" = 1 ] || fail "setup: the gate doesn't post a rule on PR 20"

no_rule none "$(current)"$'\nfactory-unrequested-rule: none'
no_rule no-verdict "$RULE_ONE" "$(current)" "A later note."$'\n'"$RULE_TWO"
no_rule older-head "factory-verdict: fail $OLD acceptance/5"$'\n'"$RULE_ONE" "$(current)"
no_rule older-same-head "factory-verdict: fail $HEAD_SHA acceptance/5"$'\n'"$RULE_ONE" "$(current)"
no_rule no-line "$(current)"$'\nNo findings.'
exit 0
