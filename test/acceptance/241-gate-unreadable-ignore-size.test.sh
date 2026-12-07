#!/usr/bin/env bash
# #241: Given MAX_LINES=10 and IGNORE_SIZE='(\.lock' on the trunk, AUTO_MERGE=on, and a passing risk:low PR into the trunk that
# adds 30 lines to src/big.sh, when the gate runs, then it doesn't merge, and a reason names IGNORE_SIZE.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/241-lib.sh"
unreadable_case IGNORE_SIZE main
fx_gate 9
expect_not_merged_naming IGNORE_SIZE
