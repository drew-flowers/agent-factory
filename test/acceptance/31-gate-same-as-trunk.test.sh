#!/usr/bin/env bash
# #31: Given a trunk that holds the gate's scripts, when a gate identical to the trunk's copy runs, then it
# judges the PR as before. The gate runs from a worktree of origin/main, and the PR is ready, so it merges.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_trunk_holds_gate
fx_pr 5 9
git -C "$WORK" worktree add -q --detach "$FX/gate" origin/main >/dev/null 2>&1 || fail "worktree of origin/main"
GATE="$FX/gate/skills/work-issue/tools/merge-gate.sh" fx_gate 9
expect_status 0
expect_line "check: pass"
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
