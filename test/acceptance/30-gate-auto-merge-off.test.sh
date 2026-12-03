#!/usr/bin/env bash
# #30: Given a trunk with AUTO_MERGE=off and an otherwise ready PR into it, when the gate runs, then it exits 2
# and gives one reason: "- AUTO_MERGE is off".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main off
fx_pr 5 9
fx_gate 9 --dry-run
expect_one_owner_reason "- AUTO_MERGE is off"
