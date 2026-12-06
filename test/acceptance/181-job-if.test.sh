#!/usr/bin/env bash
# #181: Each job of the lock workflow starts only for a comment on an issue, not on a PR, whose text starts with
# `factory-lock:`. Each job of the clean-up workflow starts only for a merged PR. So other events start no runner.
# "Starts": the job's if:, as GitHub reads it, is true for the event. Each copy of each workflow.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/181-lib.sh"
sha=0123456789abcdef0123456789abcdef01234567
for wf in "${LOCK_COPIES[@]}"; do
  fx_lock_event created 5 builder "factory-lock: $sha"; expect_jobs "$wf" true
  fx_lock_event created 5 builder "$(printf 'factory-lock: %s\nmore' "$sha")"; expect_jobs "$wf" true
  fx_lock_event created 5 builder "factory-lock: $sha" pr; expect_jobs "$wf" false
  fx_lock_event created 5 builder "a comment"; expect_jobs "$wf" false
  fx_lock_event created 5 builder "see factory-lock: $sha"; expect_jobs "$wf" false
  fx_lock_event created 5 builder " factory-lock: $sha"; expect_jobs "$wf" false
  fx_lock_event created 5 builder ""; expect_jobs "$wf" false
done
for wf in "${CLEANUP_COPIES[@]}"; do
  fx_pr_closed_event true issue-5-x; expect_jobs "$wf" true
  fx_pr_closed_event true feature; expect_jobs "$wf" true
  fx_pr_closed_event false issue-5-x; expect_jobs "$wf" false
done
exit 0
