#!/usr/bin/env bash
# #30: Given an otherwise ready PR into the trunk that adds big.lock, 450 lines, and the config's IGNORE_SIZE
# matches .lock files, when the gate runs, then big.lock's lines don't count towards MAX_LINES=400.
# Without big.lock the PR changes 3 lines, so the gate exits 0 with --dry-run.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
grep -q '^IGNORE_SIZE=.*\\\.lock' "$WORK/.factory/config" || fail "the config's IGNORE_SIZE doesn't name .lock"
fx_pr 5 9
fx_pr_change 5 9 big.lock "$(fx_lines 450)"
fx_gate 9 --dry-run
grep -F "changed lines is over" "$OUT" >/dev/null && fail "big.lock's lines counted"
expect_status 0
expect_line "GATE: WOULD MERGE into main"
