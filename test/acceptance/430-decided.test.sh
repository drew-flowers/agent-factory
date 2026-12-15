#!/usr/bin/env bash
# #430: Given open issue 52 that has a decision after escalation <E>, and no approval PR: pick-batch.sh prints
# "decided 52 <E>", and no line that starts with "batch 52".
# <E> is the newest escalation: the issue has an older escalation with a decision too. A PR of the branch of the
# older escalation isn't the approval PR of the newest one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo

pb_decided 52 factory:ready
old="$(pb_escalation 52)"
pb_pr 90 "decision-52-$old" milestone-13 merged
pb_comment 52 builder "factory-escalation: A second question on issue 52."
pb_comment 52 owner "factory-decision: The second answer."
run_pick 13
expect_status 0
expect_print "decided 52 $(pb_escalation 52)"
expect_no_batch 52
echo "PASS: 430-decided"
