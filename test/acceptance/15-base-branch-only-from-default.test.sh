#!/usr/bin/env bash
# #15: Given the master repo, and a develop branch whose own config sets BASE_BRANCH=develop, when the gate
# runs on a ready PR into develop, then it exits 1. Its output contains "belongs on master".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo master on
fx_branch develop master
fx_set develop BASE_BRANCH develop
fx_pr 3 7 develop
fx_gate 7 --dry-run
expect_status 1
expect_output "belongs on master"
