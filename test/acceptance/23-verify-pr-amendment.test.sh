#!/usr/bin/env bash
# #23: Given lock branches acceptance/<N> and acceptance/<N>.1 only on origin, when the commands of /verify-pr
# steps 2 and 5 run in a fresh clone, then they print the amendment reason and the diff of the tests.
# The test fills each <placeholder> in the commands. It runs the git commands of those steps, except
# `git worktree` and `git -C`, which belong to the steps for a bug.
source "$(dirname "$0")/../lib/factory.sh"
reason="the setup leaks a temporary folder"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # first lock'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
fx_write_test 5 'exit 0 # amended'
g add -A
g commit -q -m "Amend acceptance tests for #5" -m "$reason"
fx_lock_ref branch acceptance/5.1
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
[ -z "$(git -C "$ORIGIN" tag -l)" ] || fail "origin has tags"
fresh="$FX/fresh"
git clone -q "$ORIGIN" "$fresh" 2>/dev/null || fail "git clone"
skill="$ROOT/skills/verify-pr/SKILL.md"
cmds="$( { skill_step_code "$skill" 2; skill_step_code "$skill" 5; } | grep -E '^git ' | grep -vE '^git (worktree|-C)')"
[ -n "$cmds" ] || fail "no git commands in steps 2 and 5"
seen="$FX/seen"
: > "$seen"
while IFS= read -r cmd; do
  cmd="$(fill "$cmd")"
  grep -qE '<[A-Za-z_]+>' <<<"$cmd" && fail "a placeholder the test doesn't know: $cmd"
  { echo "\$ $cmd"; (cd "$fresh" && bash -c "$cmd") 2>&1; } >> "$seen"
done <<<"$cmds"
grep -qF -- "$reason" "$seen" || fail "the commands didn't print the reason:
$(cat "$seen")"
grep -qxF -- "+exit 0 # amended" "$seen" || fail "the commands didn't print the diff of the tests:
$(cat "$seen")"
