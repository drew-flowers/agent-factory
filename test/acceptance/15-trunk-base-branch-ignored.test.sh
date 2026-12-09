#!/usr/bin/env bash
# #15: Given the develop repo, and the config on develop also sets BASE_BRANCH=release, when the gate runs
# on a ready PR into develop, then it exits 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_set develop BASE_BRANCH release
fx_pr 3 7 develop
fx_gate 7 --dry-run
expect_status 0
