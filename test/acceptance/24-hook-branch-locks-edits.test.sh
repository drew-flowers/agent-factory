#!/usr/bin/env bash
# #24: Given an issue-<N>-... checkout that has acceptance/<N> as a local branch or as a remote-tracking ref,
# when an agent edits a file in ACCEPTANCE_DIR, then the hook exits 2. For both copies of the hook.
source "$(dirname "$0")/../lib/factory.sh"
for hook in $HOOK_COPIES; do
  for kind in local remote; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      fx_repo main on
      fx_issue_branch 5
      fx_write_test 5 'exit 0'
      fx_commit_here "Add acceptance tests for #5"
      if [ "$kind" = local ]; then
        g branch acceptance/5 HEAD
      else
        fx_lock_ref branch acceptance/5
        g fetch -q origin
      fi
      [ -z "$(git -C "$WORK" tag -l)" ] || fail "the checkout has tags"
      for tool in Edit Write; do
        fx_hook "$hook" "$tool" "$WORK/test/acceptance/5.test.sh"
        expect_status 2
      done
      fx_hook "$hook" Bash "echo 'exit 0' > test/acceptance/5.test.sh"
      expect_status 2
    ) || { echo "with the hook $hook and a $kind lock branch" >&2; exit 1; }
  done
done
