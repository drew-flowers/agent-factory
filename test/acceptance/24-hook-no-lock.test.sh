#!/usr/bin/env bash
# #24: Given an issue-<N>-... checkout with no lock branch and no lock tag, when an agent edits a file in
# ACCEPTANCE_DIR, then the hook exits 0. For both copies of the hook.
# Another issue's lock branch, acceptance/50, doesn't lock issue 5.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 50
fx_write_test 50 'exit 0'
fx_commit_here "Add acceptance tests for #50"
fx_lock_ref branch acceptance/50
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g fetch -q origin
for hook in $HOOK_COPIES; do
  for tool in Edit Write; do
    fx_hook "$hook" "$tool" "$WORK/test/acceptance/5.test.sh"
    [ "$STATUS" = 0 ] || fail "the hook $hook blocked $tool with no lock (exit $STATUS): $(cat "$OUT")"
  done
done
