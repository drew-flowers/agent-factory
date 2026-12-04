#!/usr/bin/env bash
# #29: Given a rebased PR with an unchanged patch and a pass verdict for its old head, when the gate runs with
# --dry-run, then it prints "verdict carried from <old head>: same patch". The issue is risk:low and
# AUTO_MERGE is on, so it exits 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
FX_LOCK=branch fx_pr 5 9
OLD_HEAD="$HEAD_SHA"
echo "a newer change on main" > "$WORK/newer.txt"
fx_commit_here "A newer change on main"
g push -q origin HEAD:main
g switch -q "$BRANCH"
g rebase -q origin/main
g push -q -f origin "$BRANCH"
NEW_HEAD="$(git -C "$WORK" rev-parse HEAD)"
[ "$NEW_HEAD" != "$OLD_HEAD" ] || fail "the rebase didn't move the PR"
git -C "$ORIGIN" update-ref refs/pull/9/head "$NEW_HEAD" || fail "update-ref"
g switch -q --detach origin/main
fx_state --arg sha "$NEW_HEAD" '.pulls["9"].head.sha = $sha'
fx_verdicts 9 "factory-verdict: pass $OLD_HEAD acceptance/5"
fx_gate 9 --dry-run
expect_line "verdict carried from $OLD_HEAD: same patch"
expect_status 0
