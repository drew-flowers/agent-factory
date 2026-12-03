#!/usr/bin/env bash
# #58: Given a PR closed without merging, or a merged PR whose head branch isn't named issue-<N>-..., when the
# script runs, then it deletes no branch.
# Not issue-<N>-...: no number, no dash after the number, other case, a prefix, and the default branch itself.
# A merged PR from a fork whose head branch is issue-5-x names a branch of the fork, so the same name on
# origin stays.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
for b in issue-5-x issue-x issue-5 Issue-5-x feature/issue-5-x milestone-2; do fx_branch "$b" main; done
refs() { git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)' refs/heads; }
before="$(refs)"

check() {
  fx_lock_workflow "$CLEANUP_WORKFLOW"
  [ "$(refs)" = "$before" ] || fail "$1: the script deleted a branch: $(diff <(echo "$before") <(refs))"
}
fx_pr_closed_event false issue-5-x; check "a PR closed without merging"
fx_pr_closed_event true issue-5-x other/fork; check "a merged PR from a fork"
for h in issue-x issue-5 Issue-5-x feature/issue-5-x milestone-2 main; do
  fx_pr_closed_event true "$h"; check "a merged PR from $h"
done
exit 0
