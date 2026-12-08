#!/usr/bin/env bash
# #241: Given each PR of the other #241 tests, into a milestone branch in place of the trunk, when the gate runs,
# then it merges and flags the same reason: one that names PROTECTED, SUPPRESSIONS or IGNORE_SIZE.
source "$(dirname "$0")/../lib/factory.sh"
for s in PROTECTED SUPPRESSIONS IGNORE_SIZE; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/241-lib.sh"
    unreadable_case "$s" milestone-2
    fx_gate 9
    expect_merged_flagging "$s"
  ) || { echo "in the case: $s" >&2; exit 1; }
done
