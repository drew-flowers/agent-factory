#!/usr/bin/env bash
# #215: Given a PR whose head changes REVIEW.md, when someone runs that command for the PR's base branch, then it
# prints the base branch's REVIEW.md, not the head's.
# "That command" and the repo: see 215-lib.sh. The clone is at the PR's head, with its own change to REVIEW.md in
# the working tree too. "Prints" is byte for byte, on standard output. From the clone's root and from a folder in
# it, and for a base named main and one named milestone-2.
# "The base branch's": the branch on origin as it is now. In one case the base on origin, milestone-2, changed
# REVIEW.md again after the clone last fetched, so the clone's own copy of the base is stale. That command must print
# the newer file.
# #215: Given a base branch with no REVIEW.md, when someone runs that command, then it prints nothing and exits 0.
# The PR's head adds a REVIEW.md, and the clone is at the PR's head. "Prints nothing": no bytes on standard output
# or standard error. For a base named main and one named milestone-2.
# The repo is built once for each base, and each case restores it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/215-lib.sh"

# pr_on <base>: as review_pr in 215-lib.sh, on the saved repo of <base>, which has the branch <base> on origin.
pr_on() {
  fx_restore "$1"
  fx_on "$1"
  review_bytes "$WORK/REVIEW.md" "base rule"
  fx_commit "$1" "Add REVIEW.md on $1"
  cp "$WORK/REVIEW.md" "$FX/base-review"
  fx_issue_branch 5 "$1"
  review_bytes "$WORK/REVIEW.md" "head rule"
  fx_commit_here "Drop the base rule"
  g push -q origin "HEAD:refs/heads/$BRANCH" "HEAD:refs/pull/9/head"
  g switch -q --detach "$BRANCH"
  review_bytes "$WORK/REVIEW.md" "local rule"
}

fx_repo main
fx_save main
fx_branch milestone-2 main
fx_save milestone-2

for base in main milestone-2; do
  ( pr_on "$base"
    run_review "$WORK" "$base"
    expect_base_review
    mkdir -p "$WORK/sub/dir"
    run_review "$WORK/sub/dir" "$base"
    expect_base_review
  ) || { echo "with base: $base" >&2; exit 1; }
done

( pr_on milestone-2
  git clone -q "$ORIGIN" "$FX/other" 2>/dev/null || fail "git clone"
  git -C "$FX/other" switch -q milestone-2 || fail "git switch"
  review_bytes "$FX/other/REVIEW.md" "newer base rule"
  git -C "$FX/other" commit -q -am "Change REVIEW.md on milestone-2" || fail "git commit"
  git -C "$FX/other" push -q origin milestone-2 || fail "git push"
  cp "$FX/other/REVIEW.md" "$FX/base-review"
  run_review "$WORK" milestone-2
  expect_base_review
) || { echo "with a base that changed after the clone fetched it" >&2; exit 1; }

for base in main milestone-2; do
  ( fx_restore "$base"
    fx_issue_branch 5 "$base"
    review_bytes "$WORK/REVIEW.md" "head rule"
    fx_commit_here "Add REVIEW.md"
    g push -q origin "HEAD:refs/heads/$BRANCH" "HEAD:refs/pull/9/head"
    run_review "$WORK" "$base"
    expect_status 0
    [ ! -s "$OUT" ] || fail "it printed something"
  ) || { echo "with no REVIEW.md on base: $base" >&2; exit 1; }
done
exit 0
