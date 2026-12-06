#!/usr/bin/env bash
# #228: Given an issue labelled factory:no-lock with no lock tag on origin, and a PR into the trunk that changes
# only Markdown files and files in EVALS_DIR, with a verdict "factory-verdict: pass <head> none", and the check and
# CI pass, when the gate runs, then it prints "GATE: NEEDS OWNER" with the reason "issue #N has no locked tests".
# AUTO_MERGE is on and the issue is risk:low, so that is the one reason. The PR doesn't merge, with --dry-run or
# without.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/228-lib.sh"
nolock_repo on
nolock_branch main
nolock_open main
fx_gate 9 --dry-run
expect_one_owner_reason "- issue #5 has no locked tests"
fx_gate 9
expect_one_owner_reason "- issue #5 has no locked tests"
state_is '.pulls["9"].merged == false'
exit 0
