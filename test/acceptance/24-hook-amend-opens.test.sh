#!/usr/bin/env bash
# #24: Given the same checkout after lock-tests.sh --amend, when an agent edits a file in ACCEPTANCE_DIR, then
# the hook exits 0. For both copies of the hook.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
git -C "$WORK" rev-parse -q --verify refs/remotes/origin/acceptance/5 >/dev/null || fail "the clone has no lock branch"
fx_lock --amend "the test leaks a temporary folder"
expect_status 0
for hook in $HOOK_COPIES; do
  for tool in Edit Write; do
    fx_hook "$hook" "$tool" "$WORK/test/acceptance/5.test.sh"
    [ "$STATUS" = 0 ] || fail "the hook $hook blocked $tool during an amendment (exit $STATUS): $(cat "$OUT")"
  done
done
