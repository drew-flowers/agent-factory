#!/usr/bin/env bash
# #58: Given tags acceptance/5 and acceptance/5.1, when the script runs, then origin still has both tags at the
# same commits.
# Issue 5 is closed and its lock branches exist too, so the script is deleting lock branches when it meets the
# tags. The tags are at different commits.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue 5 closed
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g push -q origin "$BRANCH"
first="$(git -C "$WORK" rev-parse HEAD)"
fx_write_test 5 'exit 0 # fixed'
fx_commit_here "Amend acceptance tests for #5"
g push -q origin "$BRANCH"
second="$(git -C "$WORK" rev-parse HEAD)"
git -C "$WORK" tag acceptance/5 "$first" || fail "setup: tag"
git -C "$WORK" tag -a acceptance/5.1 -m acceptance/5.1 "$second" || fail "setup: tag"
git -C "$WORK" push -q origin refs/tags/acceptance/5 refs/tags/acceptance/5.1 || fail "setup: push tags"
fx_branch acceptance/5 main
fx_branch acceptance/5.1 main
tags_before="$(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)' refs/tags)"

fx_pr_closed_event true "$BRANCH"
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
[ "$(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)' refs/tags)" = "$tags_before" ] \
  || fail "the tags changed: $(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)' refs/tags)"
[ "$(fx_tag acceptance/5)" = "$first" ] || fail "acceptance/5 isn't at $first"
[ "$(fx_tag acceptance/5.1)" = "$second" ] || fail "acceptance/5.1 isn't at $second"
fx_has_branch acceptance/5 && fail "setup: the lock branches should have gone, so the script ran"
exit 0
