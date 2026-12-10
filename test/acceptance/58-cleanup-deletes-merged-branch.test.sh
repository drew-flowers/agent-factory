#!/usr/bin/env bash
# #58: Given a merged PR whose head branch issue-5-x is on origin, when the script runs, then origin no longer has
# issue-5-x.
# Other branches stay: the default branch, and another issue's branch issue-50-y.
# #58: Given a PR closed without merging, or a merged PR whose head branch isn't named issue-<N>-..., when the
# script runs, then it deletes no branch.
# Not issue-<N>-...: no number, no dash after the number, other case, a prefix, and the default branch itself.
# A merged PR from a fork whose head branch is issue-5-x names a branch of the fork, so the same name on
# origin stays.
# Each of these cases has its own origin, holding main and the head branch only. On macOS, whose file system
# ignores case, issue-5-x and Issue-5-x can't both exist in one repo.
# #58: Given tags acceptance/5 and acceptance/5.1, when the script runs, then origin still has both tags at the
# same commits.
# Issue 5 is closed, and branches with the tags' names exist too. The tags are at different commits.
# Each case starts from one saved repo with main alone.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_save repo

fx_branch issue-5-x main
fx_branch issue-50-y main
fx_pr_closed_event true issue-5-x
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
fx_has_branch issue-5-x && fail "origin still has issue-5-x"
fx_has_branch issue-50-y || fail "origin lost issue-50-y"
fx_has_branch main || fail "origin lost main"

# check <merged> <head> [head-repo]: a closed PR from <head> deletes no branch.
check() {
  ( fx_restore repo
    [ "$2" = main ] || git -C "$ORIGIN" update-ref "refs/heads/$2" refs/heads/main || fail "setup: branch $2"
    refs() { git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)' refs/heads; }
    before="$(refs)"
    fx_has_branch "$2" || fail "setup: origin has no branch $2"
    fx_pr_closed_event "$1" "$2" ${3:+"$3"}
    fx_lock_workflow "$CLEANUP_WORKFLOW"
    [ "$(refs)" = "$before" ] || fail "the script deleted a branch: $(diff <(echo "$before") <(refs))"
  ) || { echo "with merged=$1, head $2${3:+ from $3}" >&2; exit 1; }
}
check false issue-5-x
check true issue-5-x other/fork
for h in issue-x issue-5 Issue-5-x feature/issue-5-x milestone-2 main; do check true "$h"; done

fx_restore repo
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
exit 0
