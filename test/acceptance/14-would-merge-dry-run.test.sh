#!/usr/bin/env bash
# #14: Given a REST-only gh, a ready PR and AUTO_MERGE=on, when the gate runs with --dry-run, then it exits 0.
# Its output has the line "GATE: WOULD MERGE into main".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 3 7
fx_gate 7 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into main"
