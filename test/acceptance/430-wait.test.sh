#!/usr/bin/env bash
# #430: Given open issue 52 that waits for the owner: pick-batch.sh <M> prints the line "wait 52", and no line that
# starts with "batch 52". The labels of issue 52 in the cases: factory:needs-human alone, with factory:in-progress,
# with factory:review, with factory:ready, and with type:bug.
# Each case starts from the same fake GitHub. Issue 60 is ready, so a batch could be picked.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo

for extra in "" factory:in-progress factory:review factory:ready type:bug,factory:ready; do
  pb_reset
  pb_wait 52 "$extra"
  pb_issue 60 factory:ready
  run_pick 13
  expect_status 0
  expect_print "wait 52"
  expect_no_batch 52
done
echo "PASS: 430-wait"
