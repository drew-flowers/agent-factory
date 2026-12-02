#!/usr/bin/env bash
# #15: Given the master repo with AUTO_MERGE=off, when the gate runs on a ready PR into master, then the gate exits 2.
# Its output names AUTO_MERGE, and no line contains the word main.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo master off
fx_pr 3 7 master
fx_gate 7 --dry-run
expect_status 2
expect_output AUTO_MERGE
if grep -qw main "$OUT"; then fail "a line contains the word main"; fi
