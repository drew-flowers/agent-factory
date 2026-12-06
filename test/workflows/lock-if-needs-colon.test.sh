#!/usr/bin/env bash
# The lock workflow's jobs start for a comment whose text starts with `factory-lock:`, colon included, and for no
# other text that only starts with `factory-lock`. Each copy. Extends 181-job-if.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/181-lib.sh"
sha=0123456789abcdef0123456789abcdef01234567
for wf in "${LOCK_COPIES[@]}"; do
  fx_lock_event created 5 builder "factory-lock: $sha"; expect_jobs "$wf" true
  for body in "factory-lock $sha" "factory-lockdown $sha" "factory-lockx: $sha" "factory-lock" "factory-lock-$sha" \
              "factory-lock;$sha" "$(printf 'factory-lock\n: %s' "$sha")" "factory-lock : $sha"; do
    fx_lock_event created 5 builder "$body"; expect_jobs "$wf" false
  done
done
exit 0
