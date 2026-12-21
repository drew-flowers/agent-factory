#!/usr/bin/env bash
# #515: Given issue 5 has had no builder, and so no fail verdict: builder-model.sh 5 prints one line, `sonnet` when FACTORY_BUILDER_MODEL is
# unset or empty, and the value as it is when it holds one, and exits 0.
# Issue 5 has had no builder in each case, though the fake GitHub has things like a builder's marks: the label
# factory:ready, a PR from the branch of issue 51, a comment that quotes the escalation mark after other text, and a
# decision comment.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/515-lib.sh"
bm_reset
bm_issue 5 factory:ready,risk:low
bm_issue 51 factory:in-progress
bm_pr 70 issue-51-cache open
bm_comment 5 "An earlier note: factory-escalation: is the mark of an escalation."
bm_comment 5 "factory-decision: Build it."

run_model 5
expect_model sonnet
FACTORY_BUILDER_MODEL="" run_model 5
expect_model sonnet
for value in opus haiku claude-sonnet-5-5; do
  FACTORY_BUILDER_MODEL="$value" run_model 5
  expect_model "$value"
done
echo "PASS: 515-first-builder"
