#!/usr/bin/env bash
# #228: Given a verdict that names acceptance/<N> for an issue with no lock, then the gate refuses it.
# The PR is the one of the other #228 tests, into the trunk with AUTO_MERGE on, where a verdict that names none
# sends it to the owner. Each case shows that first, so the verdict is the only thing that changes. The gate
# exits 1 for a verdict that names acceptance/5, and for others that aren't "none": an amendment's name, "none" in
# other cases, words after it, and no lock at all. A pass verdict for an earlier head with the same patch counts
# when it names none, and not when it names acceptance/5.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/228-lib.sh"
nolock_repo on
nolock_branch main
nolock_open main

# needs_owner: the gate exits 2 with the one reason for an issue with no lock.
needs_owner() {
  fx_gate 9 --dry-run
  expect_one_owner_reason "- issue #5 has no locked tests"
}

needs_owner
for lock in acceptance/5 acceptance/5.1 None NONE "none x" none. "none/acceptance/5" ""; do
  fx_verdicts 9 "factory-verdict: pass $HEAD_SHA $lock"
  fx_gate 9 --dry-run
  [ "$STATUS" = 1 ] || fail "the verdict names '$lock': expected exit status 1, got $STATUS"
  expect_line "GATE: NOT READY"
done
fx_gate 9
expect_refused

# The same patch at another commit: the branch's commit made again with another message.
old="$HEAD_SHA"
g switch -q "$BRANCH"
g commit -q --amend -m "Change the prose for #5, again"
g push -q -f origin "$BRANCH"
fx_pr_open 5 9 main
fx_state '.issues["5"].labels = [{name: "risk:low"}, {name: "factory:review"}, {name: "factory:no-lock"}]'
[ "$HEAD_SHA" != "$old" ] || fail "setup: the new head is the old one"
fx_verdicts 9 "factory-verdict: pass $old none"
needs_owner
fx_verdicts 9 "factory-verdict: pass $old acceptance/5"
fx_gate 9 --dry-run
expect_status 1
exit 0
