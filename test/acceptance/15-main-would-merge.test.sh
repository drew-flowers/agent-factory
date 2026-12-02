#!/usr/bin/env bash
# #15: Given the master repo with main in place of master, when the gate runs as in the second criterion
# (AUTO_MERGE=on), then the exit status is the same: 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 3 7 main
fx_gate 7 --dry-run
expect_status 0
