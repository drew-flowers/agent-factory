#!/usr/bin/env bash
# #15: Given the master repo with no .factory/config on master, when the gate runs on a ready PR into master,
# then it exits 1. Its output names master.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo master on
fx_on master
git -C "$WORK" rm -q .factory/config || fail "git rm"
fx_commit master "Remove the config"
fx_pr 3 7 master
fx_gate 7 --dry-run
expect_status 1
expect_output master
