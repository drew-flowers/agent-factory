#!/usr/bin/env bash
# #662: For every run of base-check.sh, git status, the HEAD of the checkout and git worktree list are the same after
# the run as before it. States: exit 0, exit 1 and exit 2.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
source "$(dirname "$0")/662-lib.sh"

base_repo
fx_issue_branch 5 main
issue_test 5
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref tag acceptance/5
g switch -q -c passes origin/main
rec_line test/acceptance/6.test.sh test/acceptance/6.test.sh
fx_commit_here "Add acceptance tests for #6"
fx_lock_ref tag acceptance/6
g switch -q "$BRANCH"
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
echo "not committed" > "$WORK/untracked.txt"

state() {
  git -C "$WORK" status --porcelain --untracked-files=all
  git -C "$WORK" rev-parse --symbolic-full-name HEAD
  git -C "$WORK" rev-parse HEAD
  git -C "$WORK" worktree list
}

# unchanged <status> <branch to check out> <issue>
unchanged() {
  local before
  g switch -q "$2"
  before="$(state)"
  base_check main "$3"
  expect_status "$1"
  [ "$(state)" = "$before" ] || fail "exit $1 changed the checkout: $(diff <(echo "$before") <(state))"
}
unchanged 1 "$BRANCH" 5
# On the branch passes, the test of issue 6 passes on main too.
unchanged 0 passes 6
unchanged 2 "$BRANCH" 7
exit 0
