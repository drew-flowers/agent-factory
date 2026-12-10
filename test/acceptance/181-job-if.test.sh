#!/usr/bin/env bash
# #181: Each job of the lock workflow starts only for a comment on an issue, not on a PR, whose text starts with
# `factory-lock:`. Each job of the clean-up workflow starts only for a merged PR. So other events start no runner.
# "Starts": the job's if:, as GitHub reads it, is true for the event. Each copy of each workflow. Each event is a
# row of a table, judged for each copy.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/181-lib.sh"
source "$(dirname "$0")/181-table-lib.sh"
sha=0123456789abcdef0123456789abcdef01234567
fx_lock_event created 5 builder "factory-lock: $sha"; if_row true
fx_lock_event created 5 builder "$(printf 'factory-lock: %s\nmore' "$sha")"; if_row true
fx_lock_event created 5 builder "factory-lock: $sha" pr; if_row false
fx_lock_event created 5 builder "a comment"; if_row false
fx_lock_event created 5 builder "see factory-lock: $sha"; if_row false
fx_lock_event created 5 builder " factory-lock: $sha"; if_row false
fx_lock_event created 5 builder ""; if_row false
lock_rows=("${IF_ROWS[@]}")
for wf in "${LOCK_COPIES[@]}"; do IF_ROWS=("${lock_rows[@]}"); run_if_rows "$wf"; done

IF_ROWS=()
fx_pr_closed_event true issue-5-x; if_row true
fx_pr_closed_event true feature; if_row true
fx_pr_closed_event false issue-5-x; if_row false
cleanup_rows=("${IF_ROWS[@]}")
for wf in "${CLEANUP_COPIES[@]}"; do IF_ROWS=("${cleanup_rows[@]}"); run_if_rows "$wf"; done
exit 0
