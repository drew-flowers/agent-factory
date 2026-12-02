#!/usr/bin/env bash
# The test-lock hook reads a Bash or PowerShell command as the shell would: quotes, tabs and line breaks
# arrive JSON-escaped, git may have options before its subcommand, and each command of a list is judged
# on its own. For both copies of the hook.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
g fetch -q origin
g tag acceptance/5

block=(
  'git push origin "HEAD:acceptance/5"'
  'git push origin "HEAD:refs/heads/acceptance/5"'
  'git -C . push origin HEAD:acceptance/5'
  'git -c push.default=current push origin HEAD:acceptance/5'
  'git --no-pager push origin HEAD:acceptance/5'
  '/usr/bin/git push origin HEAD:acceptance/5'
  '(cd . && git push origin HEAD:acceptance/5)'
  $'git status\ngit push origin HEAD:acceptance/5'
  $'git\tpush origin HEAD:acceptance/5'
  $'git status\ngit branch -f acceptance/5 HEAD'
  'git branch -f "acceptance/5" HEAD'
  'git branch -D acceptance/5 && git branch --list'
  'git branch -D acceptance/5; git branch --list "acceptance/*"'
  'git branch -f acceptance/5 HEAD --contains'
  'git -c color.ui=never branch -D acceptance/5'
  'git update-ref "refs/heads/acceptance/5" HEAD'
  "git push origin 'refs/heads/acceptance/*'"
  "git push origin '+refs/heads/acceptance/*:refs/heads/acceptance/*'"
  'git push origin "acceptance/*"'
  'git push origin HEAD:acceptance/foo'
  'git push origin HEAD:refs/heads/acceptance/5-fix'
  'git push origin HEAD:acceptance/5.1.1'
  'git push origin refs/remotes/origin/acceptance/5:refs/heads/acceptance/5'
  'git branch acceptance/foo'
  'git update-ref acceptance/5 HEAD'
  'git checkout -b acceptance/5.1'
  'git switch -c "acceptance/5.1"'
  $'git status\ngit tag -d acceptance/5'
  'git -C . tag -d acceptance/5'
  'echo x > "test/acceptance/5.test.sh"'
  'Set-Content test\acceptance\5.test.sh x'
  'git -C . checkout main -- test/acceptance'
  # A line that ends in \ or ` continues on the next line.
  $'rm \\\n test/acceptance/5.test.sh'
  $'sed -i \\\n s/x/y/ test/acceptance/5.test.sh'
  $'git checkout main -- \\\n test/acceptance'
  $'git push origin \\\n --delete acceptance/5'
  $'git push origin \\\n :refs/tags/acceptance/5'
  $'git push origin \\\r\n HEAD:acceptance/5'
  $'git branch -f \\\n acceptance/5 HEAD'
  $'Remove-Item `\n test\\acceptance\\5.test.sh'
)
allow=(
  'git branch'
  'git branch --list "acceptance/*"'
  'git branch -l acceptance/5'
  'git branch --points-at acceptance/5'
  'git -c color.ui=never branch --contains acceptance/5'
  'git fetch origin "+refs/heads/acceptance/*:refs/remotes/origin/acceptance/*"'
  'git log origin/acceptance/5'
  'git diff origin/acceptance/5 HEAD -- test/acceptance'
  'git push origin issue-5-change'
  'git push origin HEAD && bash test/acceptance/5.test.sh'
  'git checkout -b issue-6-next origin/acceptance/5'
  'git fetch origin acceptance/5'
  'git push -u origin HEAD'
  'git tag -l "acceptance/*"'
  'bash "test/acceptance/5.test.sh"'
  'Get-Content test\acceptance\5.test.sh'
)
for hook in $HOOK_COPIES; do
  for c in "${block[@]}"; do
    fx_hook "$hook" Bash "$c"
    [ "$STATUS" = 2 ] || fail "the hook $hook let through (exit $STATUS): $c"
  done
  for c in "${allow[@]}"; do
    fx_hook "$hook" Bash "$c"
    [ "$STATUS" = 0 ] || fail "the hook $hook blocked (exit $STATUS): $c: $(cat "$OUT")"
  done
done
