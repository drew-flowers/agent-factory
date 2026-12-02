#!/usr/bin/env bash
# #24: Given the same checkout, when an agent runs one of these commands, then the hook exits 2:
# - git push with an acceptance/ ref in it
# - git branch that creates, moves or deletes an acceptance/ branch
# - git update-ref with an acceptance/ ref in it
# For both copies of the hook.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
g fetch -q origin
commands=(
  "git push origin HEAD:refs/heads/acceptance/5"
  "git push origin HEAD:acceptance/5"
  "git push -f origin HEAD:refs/heads/acceptance/5"
  "git push --force origin HEAD:acceptance/5"
  "git push origin +HEAD:acceptance/5"
  "git push origin --delete acceptance/5"
  "git push origin :refs/heads/acceptance/5"
  "git push origin HEAD:refs/heads/acceptance/5.1"
  "git push -q origin issue-5-change HEAD:refs/heads/acceptance/5.1"
  "git branch acceptance/5.1"
  "git branch acceptance/5.1 HEAD"
  "git branch -f acceptance/5 HEAD"
  "git branch --force acceptance/5 HEAD"
  "git branch -d acceptance/5"
  "git branch -D acceptance/5"
  "git branch --delete acceptance/5"
  "git branch -m acceptance/5 old"
  "git branch -M issue-5-change acceptance/5"
  "git branch -m old acceptance/5.2"
  "git branch -dr origin/acceptance/5"
  "git update-ref refs/heads/acceptance/5 HEAD"
  "git update-ref refs/remotes/origin/acceptance/5 HEAD"
  "git update-ref -d refs/remotes/origin/acceptance/5"
  "cd test && git push origin HEAD:acceptance/5"
  "git status; git branch -f acceptance/5 HEAD"
)
for hook in $HOOK_COPIES; do
  for cmd in "${commands[@]}"; do
    fx_hook "$hook" Bash "$cmd"
    [ "$STATUS" = 2 ] || fail "the hook $hook let this through (exit $STATUS): $cmd"
  done
done
