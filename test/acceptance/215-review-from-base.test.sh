#!/usr/bin/env bash
# #215: Given a PR whose head changes REVIEW.md, when someone runs that command for the PR's base branch, then it
# prints the base branch's REVIEW.md, not the head's.
# "That command" and the repo: see 215-lib.sh. The clone is at the PR's head, with its own change to REVIEW.md in
# the working tree too. "Prints" is byte for byte, on standard output. From the clone's root and from a folder in
# it, and for a base named main and one named milestone-2.
for base in main milestone-2; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/215-lib.sh"
    review_pr "$base"
    run_review "$WORK" "$base"
    expect_base_review
    mkdir -p "$WORK/sub/dir"
    run_review "$WORK/sub/dir" "$base"
    expect_base_review
  ) || { echo "with base: $base" >&2; exit 1; }
done
exit 0
