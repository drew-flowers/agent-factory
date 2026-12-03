#!/usr/bin/env bash
# #27: Given an otherwise ready PR whose base gained a commit after the branch was cut, when the gate runs,
# then it exits 1 and gives one reason: "- branch is behind main: rebase it".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
echo "a newer change on main" > "$WORK/newer.txt"
fx_commit_here "A newer change on main"
g push -q origin HEAD:main
fx_gate 9 --dry-run
expect_one_refusal "- branch is behind main: rebase it"
