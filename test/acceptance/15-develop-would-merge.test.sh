#!/usr/bin/env bash
# #15: Given the develop repo, when the gate runs on a ready PR into develop, then the check passes.
# The gate exits 0, and its output has the line "GATE: WOULD MERGE into develop".
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_pr 3 7 develop
fx_gate 7 --dry-run
expect_line "check: pass"
expect_status 0
expect_line "GATE: WOULD MERGE into develop"
