#!/usr/bin/env bash
# #515: Given issue 5 has had a builder: builder-model.sh 5 prints one line, `session`, whatever FACTORY_BUILDER_MODEL
# holds, and exits 0. Each condition alone: a PR from a branch issue-5-<slug> that is open, closed or merged; a
# comment whose body starts with "factory-escalation:"; the label factory:in-progress.
# The PR case also has the PR of issue 5 behind 150 newer PRs of other issues, so it is past the first page of PRs.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/515-lib.sh"

# expect_session: builder-model.sh 5 prints `session` with FACTORY_BUILDER_MODEL unset, empty, and holding a value.
expect_session() {
  run_model 5
  expect_model session
  FACTORY_BUILDER_MODEL="" run_model 5
  expect_model session
  FACTORY_BUILDER_MODEL=opus run_model 5
  expect_model session
}

for state in open closed merged; do
  bm_reset
  bm_issue 5
  bm_pr 6 issue-5-cache "$state"
  expect_session
done

bm_reset
bm_issue 5
bm_pr 6 issue-5-cache closed
fx_state '.pulls += ([range(100; 250) | {key: tostring, value: {number: ., state: "open", draft: false, merged: false,
  merged_at: null, body: "", head: {ref: "issue-\(.)-other", sha: "0000000000000000000000000000000000000000"},
  base: {ref: "milestone-13"}}}] | from_entries)'
expect_session

bm_reset
bm_issue 5
bm_comment 5 "factory-escalation: Which way does issue 5 go?"
expect_session

bm_reset
bm_issue 5 factory:in-progress,risk:low
expect_session
echo "PASS: 515-later-builder"
