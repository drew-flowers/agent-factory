#!/usr/bin/env bash
# #215: Given a PR whose head changes REVIEW.md, when someone runs that command for the PR's base branch, then it
# prints the base branch's REVIEW.md, not the head's.
# "The base branch's": the branch on origin as it is now. Here the base on origin changed REVIEW.md again after the
# clone last fetched, so the clone's own copy of the base is stale. That command must print the newer file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/215-lib.sh"
review_pr milestone-2
git clone -q "$ORIGIN" "$FX/other" 2>/dev/null || fail "git clone"
git -C "$FX/other" switch -q milestone-2 || fail "git switch"
review_bytes "$FX/other/REVIEW.md" "newer base rule"
git -C "$FX/other" commit -q -am "Change REVIEW.md on milestone-2" || fail "git commit"
git -C "$FX/other" push -q origin milestone-2 || fail "git push"
cp "$FX/other/REVIEW.md" "$FX/base-review"
run_review "$WORK" milestone-2
expect_base_review
exit 0
