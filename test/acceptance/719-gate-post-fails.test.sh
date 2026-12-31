#!/usr/bin/env bash
# #719, criterion 3: when the gate can't put the rules on the open milestone PR, it doesn't merge.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/719-lib.sh"
ur_repo
ur_verdict "$RULE_ONE"
ur_milestone_pr
fx_save open

# fails <regex of the call that fails> <name>: the gate exits 1, gives a line that names <name>, and doesn't merge.
fails() {
  fx_restore open
  FAKE_GH_FAIL="$1" fx_gate 9
  expect_status 1
  expect_line "GATE: NOT READY"
  grep -qE -- "^- .*$2" "$OUT" || fail "no line names $2 when the call $1 fails"
  state_is '.pulls["9"].merged == false'
}
fails '^POST .*issues/20/comments' '(PR 20|PR #20)([^0-9]|$)'
fails '^GET .*/pulls\?' 'milestone-7'
fails '^GET .*issues/20/comments' 'milestone-7'
exit 0
