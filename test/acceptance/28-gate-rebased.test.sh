#!/usr/bin/env bash
# #28: Given a PR that a rebase moved onto a newer main, with its locked tests unchanged, when the gate runs,
# then it prints none of the lines for the rules that protect locked tests.
# The rebase rewrites the commits that acceptance/5 points at, so the lock and the PR share no commit.
# The verdict names the PR's head before the rebase, so the gate carries it. The gate exits 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
FX_LOCK=branch fx_pr 5 9
echo "a newer change on main" > "$WORK/newer.txt"
fx_commit_here "A newer change on main"
g push -q origin HEAD:main
g switch -q "$BRANCH"
g rebase -q origin/main
g push -q -f origin "$BRANCH"
NEW_SHA="$(git -C "$WORK" rev-parse HEAD)"
[ "$NEW_SHA" != "$HEAD_SHA" ] || fail "the rebase didn't move the PR"
git -C "$WORK" merge-base --is-ancestor "$(git -C "$ORIGIN" rev-parse acceptance/5)" "$NEW_SHA" \
  && fail "the lock is still an ancestor of the rebased PR"
git -C "$ORIGIN" update-ref refs/pull/9/head "$NEW_SHA" || fail "update-ref"
g switch -q --detach origin/main
fx_state --arg sha "$NEW_SHA" '.pulls["9"].head.sha = $sha'
fx_gate 9 --dry-run
grep -E -- "$LOCK_LINES" "$OUT" > "$FX/lock-lines" && fail "the gate printed: $(cat "$FX/lock-lines")"
expect_status 0
