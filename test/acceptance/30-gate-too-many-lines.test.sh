#!/usr/bin/env bash
# #30: Given an otherwise ready PR into the trunk that changes 453 lines, over MAX_LINES=400, when the gate
# runs, then it exits 2 and gives one reason: "- <N> changed lines is over the 400 limit".
# The PR adds the acceptance test (2 lines), change-5.txt (1 line) and big.txt (450 lines). The count that the
# reason gives belongs to #214's tests, which decide whether the acceptance test counts (ADR 0030).
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
grep -qx 'MAX_LINES=400' "$WORK/.factory/config" || fail "the config doesn't set MAX_LINES=400"
fx_pr 5 9
fx_pr_change 5 9 big.txt "$(fx_lines 450)"
fx_gate 9 --dry-run
expect_status 2
expect_line "GATE: NEEDS OWNER"
reasons="$(grep -E '^- ' "$OUT" | sed 's/[[:space:]]*$//')"
[[ "$reasons" =~ ^-\ [0-9]+\ changed\ lines\ is\ over\ the\ 400\ limit$ ]] || fail "expected one size reason, got: $reasons"
