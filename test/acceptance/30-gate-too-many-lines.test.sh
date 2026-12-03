#!/usr/bin/env bash
# #30: Given an otherwise ready PR into the trunk that changes 453 lines, over MAX_LINES=400, when the gate
# runs, then it exits 2 and gives one reason: "- 453 changed lines is over the 400 limit".
# The PR adds the acceptance test (2 lines), change-5.txt (1 line) and big.txt (450 lines).
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
grep -qx 'MAX_LINES=400' "$WORK/.factory/config" || fail "the config doesn't set MAX_LINES=400"
fx_pr 5 9
fx_pr_change 5 9 big.txt "$(fx_lines 450)"
fx_gate 9 --dry-run
expect_one_owner_reason "- 453 changed lines is over the 400 limit"
