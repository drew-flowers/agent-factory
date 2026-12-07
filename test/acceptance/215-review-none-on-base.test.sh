#!/usr/bin/env bash
# #215: Given a base branch with no REVIEW.md, when someone runs that command, then it prints nothing and exits 0.
# "That command": see 215-lib.sh. The PR's head adds a REVIEW.md, and the clone is at the PR's head. "Prints
# nothing": no bytes on standard output or standard error. For a base named main and one named milestone-2.
for base in main milestone-2; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/215-lib.sh"
    fx_repo main
    [ "$base" = main ] || fx_branch "$base" main
    fx_issue_branch 5 "$base"
    review_bytes "$WORK/REVIEW.md" "head rule"
    fx_commit_here "Add REVIEW.md"
    g push -q origin "HEAD:refs/heads/$BRANCH" "HEAD:refs/pull/9/head"
    run_review "$WORK" "$base"
    expect_status 0
    [ ! -s "$OUT" ] || fail "it printed something"
  ) || { echo "with base: $base" >&2; exit 1; }
done
exit 0
