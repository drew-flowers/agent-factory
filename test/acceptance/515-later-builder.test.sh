#!/usr/bin/env bash
# Given issue 5's PRs hold two fail verdicts or more: builder-model.sh 5 prints one line, `session`, whatever
# FACTORY_BUILDER_MODEL holds, and exits 0. The verdicts count across its PRs, open, closed or merged. Given fewer
# than two, each later builder gets FACTORY_BUILDER_MODEL, or `sonnet`, as a first builder does: an escalation, the
# label factory:in-progress and one fail verdict don't change the model (ADR 0067).
# The PR case also has the PR of issue 5 behind 150 newer PRs of other issues, so it is past the first page of PRs.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/515-lib.sh"

# expect_both <model>: builder-model.sh 5 prints <model> with FACTORY_BUILDER_MODEL unset, and `opus`, or <model>
# when <model> is `sonnet`, with it set to opus.
expect_both() {
  run_model 5
  expect_model "$1"
  FACTORY_BUILDER_MODEL=opus run_model 5
  if [ "$1" = session ]; then expect_model session; else expect_model opus; fi
}

fail_verdict() { bm_comment "$1" "factory-verdict: fail 0000000000000000000000000000000000000000 none"; }

for state in open closed merged; do
  bm_reset
  bm_issue 5 factory:in-progress,risk:low
  bm_pr 6 issue-5-cache "$state"
  fail_verdict 6
  expect_both sonnet
  fail_verdict 6
  expect_both session
done

bm_reset
bm_issue 5
bm_pr 6 issue-5-cache closed
bm_pr 7 issue-5-cache-again open
fail_verdict 6
fail_verdict 7
fx_state '.pulls += ([range(100; 250) | {key: tostring, value: {number: ., state: "open", draft: false, merged: false,
  merged_at: null, body: "", head: {ref: "issue-\(.)-other", sha: "0000000000000000000000000000000000000000"},
  base: {ref: "milestone-13"}}}] | from_entries)'
expect_both session

bm_reset
bm_issue 5
bm_comment 5 "factory-escalation: Which way does issue 5 go?"
bm_pr 6 issue-5-cache open
bm_comment 6 "factory-verdict: pass 0000000000000000000000000000000000000000 none"
bm_comment 6 "An earlier note: factory-verdict: fail is the mark of a fail."
fail_verdict 6
expect_both sonnet
echo "PASS: 515-later-builder"
