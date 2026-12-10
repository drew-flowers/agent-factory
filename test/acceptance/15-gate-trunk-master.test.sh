#!/usr/bin/env bash
# #15: Given the master repo, whose default branch master sets no BASE_BRANCH:
# - with AUTO_MERGE=on, when the gate runs on a ready PR into master, then it exits 0. Its output has the line
#   "GATE: WOULD MERGE into master".
# - with AUTO_MERGE=off, when the gate runs on a ready PR into master, then it exits 2. Its output names
#   AUTO_MERGE, and no line contains the word main.
# - with no .factory/config on master, when the gate runs on a ready PR into master, then it exits 1. Its output
#   names master.
# - with a develop branch whose own config sets BASE_BRANCH=develop, when the gate runs on a ready PR into develop,
#   then it exits 1. Its output contains "belongs on master".
source "$(dirname "$0")/../lib/factory.sh"
fx_save empty
fx_repo master on
fx_save repo

fx_pr 3 7 master
fx_gate 7 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into master"

fx_restore empty
fx_repo master off
fx_pr 3 7 master
fx_gate 7 --dry-run
expect_status 2
expect_output AUTO_MERGE
if grep -qw main "$OUT"; then fail "a line contains the word main"; fi

fx_restore repo
fx_on master
git -C "$WORK" rm -q .factory/config || fail "git rm"
fx_commit master "Remove the config"
fx_pr 3 7 master
fx_gate 7 --dry-run
expect_status 1
expect_output master

fx_restore repo
fx_branch develop master
fx_set develop BASE_BRANCH develop
fx_pr 3 7 develop
fx_gate 7 --dry-run
expect_status 1
expect_output "belongs on master"
