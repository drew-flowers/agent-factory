#!/usr/bin/env bash
# #24: Given a checkout that only a lock tag acceptance/<N> locks, when an agent edits a file in ACCEPTANCE_DIR,
# then the hook exits 2. For both copies of the hook.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g tag acceptance/5
git -C "$WORK" for-each-ref --format='%(refname)' | grep -q 'heads/acceptance\|remotes/origin/acceptance' && fail "the checkout has a lock branch"
for hook in $HOOK_COPIES; do
  for tool in Edit Write; do
    fx_hook "$hook" "$tool" "$WORK/test/acceptance/5.test.sh"
    [ "$STATUS" = 2 ] || fail "the hook $hook let $tool through (exit $STATUS)"
  done
done
