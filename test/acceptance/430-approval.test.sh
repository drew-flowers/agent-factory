#!/usr/bin/env bash
# #430: Given open issue 52 that has a decision after escalation <E>, and approval PR <PR>: pick-batch.sh prints
# "approval 52 <PR> open", "approval 52 <PR> closed" or "approval 52 <PR> merged", for a PR that is open, closed with
# no merge, or merged. It prints no line that starts with "batch 52".
# Each case starts from the same fake GitHub.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo

for state in open closed merged; do
  pb_reset
  pb_decided 52 factory:in-progress
  pb_pr 91 "decision-52-$(pb_escalation 52)" milestone-13 "$state"
  run_pick 13
  expect_status 0
  expect_print "approval 52 91 $state"
  expect_no_batch 52
done
echo "PASS: 430-approval"
