#!/usr/bin/env bash
# #30: Given an otherwise ready PR into the trunk that changes CLAUDE.md, a protected path, when the gate runs,
# then it exits 2 and gives one reason: "- touches protected paths: CLAUDE.md".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_pr_change 5 9 CLAUDE.md "Notes for Claude."
fx_gate 9 --dry-run
expect_one_owner_reason "- touches protected paths: CLAUDE.md"
