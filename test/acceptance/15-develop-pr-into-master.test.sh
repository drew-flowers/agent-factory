#!/usr/bin/env bash
# #15: Given the develop repo, when the gate runs on a ready PR into master, then it exits 1.
# Its output has a line that contains "belongs on develop".
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_pr 3 7 master
fx_gate 7 --dry-run
expect_status 1
expect_output "belongs on develop"
