#!/usr/bin/env bash
# #27: Given an otherwise ready PR whose body doesn't close its issue, when the gate runs, then it exits 1 and
# gives one reason: "- PR body doesn't close #5". The body closes #55, which isn't #5.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_state '.pulls["9"].body = "Closes #55"'
fx_gate 9 --dry-run
expect_one_refusal "- PR body doesn't close #5"
