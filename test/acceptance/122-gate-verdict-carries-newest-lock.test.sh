#!/usr/bin/env bash
# #122: Given a pass verdict for an earlier head with the same patch, when the gate runs, then the verdict carries
# over only if it names the newest lock.
# The earlier head is the PR's head before a rebase onto a main that moved in another file. The issue has one
# amendment, so the newest lock is acceptance/5.1. A verdict for the earlier head that names acceptance/5, or no
# lock, doesn't carry over: the gate exits 1 and prints no "verdict carried" line. One that names acceptance/5.1
# carries over, and the gate would merge the PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/122-lib.sh"
locked_pr 1
OLD_HEAD="$HEAD_SHA"
echo "a newer change on main" > "$WORK/newer.txt"
fx_commit main "A newer change on main"
g switch -q "$BRANCH"
g rebase -q origin/main
g push -q -f origin "$BRANCH"
NEW_HEAD="$(git -C "$WORK" rev-parse HEAD)"
[ "$NEW_HEAD" != "$OLD_HEAD" ] || fail "setup: the rebase didn't move the PR"
git -C "$ORIGIN" update-ref refs/pull/9/head "$NEW_HEAD" || fail "update-ref"
g switch -q --detach origin/main
fx_state --arg sha "$NEW_HEAD" '.pulls["9"].head.sha = $sha'

for verdict in "factory-verdict: pass $OLD_HEAD acceptance/5" "factory-verdict: pass $OLD_HEAD"; do
  fx_verdicts 9 "$verdict"
  refused
  ! grep -qF "verdict carried" "$OUT" || fail "the gate carried over the verdict: $verdict"
  fx_gate 9 --dry-run
  ! grep -qF "verdict carried" "$OUT" || fail "with --dry-run, the gate carried over the verdict: $verdict"
done

fx_verdicts 9 "factory-verdict: pass $OLD_HEAD acceptance/5.1"
would_merge
expect_line "verdict carried from $OLD_HEAD: same patch"
exit 0
