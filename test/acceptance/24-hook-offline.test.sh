#!/usr/bin/env bash
# #24: Given a locked checkout whose origin URL points at a path that doesn't exist, when an agent edits a file
# in ACCEPTANCE_DIR, then the hook exits 2. For both copies of the hook.
# The lock is a remote-tracking ref only, so the hook must find it without asking origin.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
g fetch -q origin
g remote set-url origin "$FX/no-such-origin.git"
for hook in $HOOK_COPIES; do
  for tool in Edit Write; do
    fx_hook "$hook" "$tool" "$WORK/test/acceptance/5.test.sh"
    [ "$STATUS" = 2 ] || fail "the hook $hook let $tool through (exit $STATUS)"
  done
done
