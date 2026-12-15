#!/usr/bin/env bash
# #430: Given open issue 53 whose "Depends on" names waiting issue 52: pick-batch.sh prints
# "wait 53 depends on #52", and no line that starts with "batch 53".
# Each case starts from the same fake GitHub: issue 53 is ready, or is one that an earlier run started.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo

for labels in factory:ready factory:in-progress factory:review; do
  pb_reset
  pb_wait 52
  pb_issue 53 "$labels" "#52"
  run_pick 13
  expect_status 0
  expect_print "wait 53 depends on #52"
  expect_no_batch 53
done
echo "PASS: 430-wait-depends"
