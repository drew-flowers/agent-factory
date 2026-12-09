#!/usr/bin/env bash
# #15: Given the master repo with AUTO_MERGE=on, when the gate runs on a ready PR into master, then it exits 0.
# Its output has the line "GATE: WOULD MERGE into master".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo master on
fx_pr 3 7 master
fx_gate 7 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into master"
