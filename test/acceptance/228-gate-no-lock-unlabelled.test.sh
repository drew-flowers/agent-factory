#!/usr/bin/env bash
# #228: Given an issue without the label factory:no-lock and with no lock, then the gate refuses as it does today:
# "- no acceptance tests locked (acceptance/<N> is missing)".
# The PR changes only Markdown and evals, into the trunk with AUTO_MERGE on, and the issue is risk:low. With a
# verdict that names acceptance/5, that is the one reason. With a verdict that names none, it's one of the reasons.
# The cases: no label but risk:low and factory:review, and labels that are near factory:no-lock but aren't it.
source "$(dirname "$0")/../lib/factory.sh"
for label in "" factory:no-locks factory:no-lock-x no-lock "factory:no lock" factory:nolock "factory:no-lock " \
             " factory:no-lock" factory:no-lock.; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/228-lib.sh"
    nolock_repo on
    nolock_branch main
    nolock_open main
    if [ -n "$label" ]; then nolock_labels risk:low factory:review "$label"; else nolock_labels risk:low factory:review; fi
    fx_verdicts 9 "factory-verdict: pass $HEAD_SHA acceptance/5"
    fx_gate 9 --dry-run
    expect_one_refusal "- no acceptance tests locked (acceptance/5 is missing)"
    fx_verdicts 9 "factory-verdict: pass $HEAD_SHA none"
    fx_gate 9
    expect_refused
    expect_line "- no acceptance tests locked (acceptance/5 is missing)"
  ) || { echo "in the case: the label '$label'" >&2; exit 1; }
done
exit 0
