#!/usr/bin/env bash
# #27: Given an otherwise ready PR into main for an issue in milestone 2, when the gate runs, then it exits 1
# and gives one reason: "- PR targets main, but issue #5 belongs on milestone-2".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_state '.issues["5"].milestone = {number: 2, title: "Two"}'
fx_gate 9 --dry-run
expect_one_refusal "- PR targets main, but issue #5 belongs on milestone-2"
