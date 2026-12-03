#!/usr/bin/env bash
# #58: Given a PR closed without merging, or a merged PR whose head branch isn't named issue-<N>-..., when the
# script runs, then it deletes no branch.
# Not issue-<N>-...: no number, no dash after the number, other case, a prefix, and the default branch itself.
# A merged PR from a fork whose head branch is issue-5-x names a branch of the fork, so the same name on
# origin stays.
# Each case has its own origin, holding main and the head branch only. On macOS, whose file system ignores
# case, issue-5-x and Issue-5-x can't both exist in one repo.
source "$(dirname "$0")/../lib/factory.sh"

# check <merged> <head> [head-repo]: a closed PR from <head> deletes no branch.
check() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    [ "$2" = main ] || fx_branch "$2" main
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
exit 0
