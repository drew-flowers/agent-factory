#!/usr/bin/env bash
# #29: Given an otherwise ready PR whose only pass verdict names another commit with a different patch, when
# the gate runs, then it exits 1 with "- no verdict for <head>: run verify-pr".
# The other commit is on another branch on origin, so the gate can read its patch.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
g switch -q -c other origin/main
echo "a different change" > "$WORK/other.txt"
fx_commit_here "A different change"
g push -q origin other
other="$(git -C "$WORK" rev-parse HEAD)"
g switch -q --detach origin/main
fx_verdicts 9 "factory-verdict: pass $other acceptance/5"
fx_gate 9 --dry-run
expect_one_refusal "- no verdict for $HEAD_SHA: run verify-pr"
grep -F "verdict carried" "$OUT" >/dev/null && fail "the gate carried the verdict from a different patch"
exit 0
