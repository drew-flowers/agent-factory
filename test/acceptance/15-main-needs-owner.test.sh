#!/usr/bin/env bash
# #15: Given the master repo with main in place of master, when the gate runs as in the first criterion
# (AUTO_MERGE=off), then the exit status is the same: 2.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main off
fx_pr 3 7 main
fx_gate 7 --dry-run
expect_status 2
