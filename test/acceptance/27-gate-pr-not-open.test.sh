#!/usr/bin/env bash
# #27: Given an otherwise ready PR that is closed, when the gate runs, then it exits 1 and gives one reason:
# "- PR isn't open".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_state '.pulls["9"].state = "closed"'
fx_gate 9 --dry-run
expect_one_refusal "- PR isn't open"
