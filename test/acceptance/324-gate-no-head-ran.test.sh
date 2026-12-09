#!/usr/bin/env bash
# #324: Given a ready PR none of whose heads had a CI run, then the gate's CI rule passes.
# The repo has an active workflow. Commits that aren't heads of the PR had runs: the base branch's commit, and the
# head of another branch. "Passes this rule": the PR is otherwise ready, and AUTO_MERGE is on, so the gate merges it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/324-lib.sh"
ci_pr
base_and_other_branch_ran
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
exit 0
