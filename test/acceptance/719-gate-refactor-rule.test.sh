#!/usr/bin/env bash
# #719, criterion 6: a refactor that changes a named test goes to the owner, and the comment quotes its rule. The
# gate posts nothing on the milestone PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/719-lib.sh"
fx_repo main off
fx_on main
mkdir -p "$WORK/test/acceptance"
printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/1.test.sh"
fx_commit main "Add a test"
fx_branch milestone-7
fx_issue_branch 5 milestone-7
echo "# a new name" >> "$WORK/test/acceptance/1.test.sh"
fx_commit_here "Refactor for #5"
fx_pr_open 5 9 milestone-7
fx_state '.issues["5"].milestone = {number: 7, title: "Seven"}
          | .issues["5"].labels = [{name: "risk:low"}, {name: "factory:review"}, {name: "factory:refactor"}]
          | .issues["5"].body = "## Locked tests\n- `test/acceptance/1.test.sh`\n"'
fx_verdicts 9 "factory-verdict: pass $HEAD_SHA none"$'\n'"$RULE_TWO"
ur_milestone_pr

fx_gate 9
expect_status 2
expect_line "GATE: NEEDS OWNER"
state_is '.pulls["9"].merged == false'
jq -r '.comments["9"][].body' "$FAKE_GH_STATE" | grep '^Gate passed its checks but needs the owner:' \
  | grep -qF -- "$FLAG_TWO" || fail "the comment to the owner doesn't quote the rule"
[ "$(ur_count 20)" = 0 ] || fail "the gate posted on PR 20"
exit 0
