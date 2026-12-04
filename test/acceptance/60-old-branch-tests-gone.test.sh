#!/usr/bin/env bash
# #60: Given the locked acceptance tests of closed issues that test lock branches as such, this PR deletes them.
# Tests that only need a lock keep working because the shared test helpers make tags.
# The tests of the gate and the skills that test lock branches as such, from #23: a lock that is both a branch and
# a tag, mixed amendments, a branch that wins over a tag, the gate after lock-tests.sh pushed a branch, and the
# /shape and /verify-pr commands that read branches. The tests of lock-tests.sh are #61's.
# The helpers: fx_lock_ref and fx_pr with FX_LOCK, which old tests call with "branch", make a tag and no branch.
source "$(dirname "$0")/../lib/factory.sh"
for t in 23-gate-amendment-counted-once 23-gate-amendments-mixed 23-gate-branch-over-tag 23-gate-after-lock \
         23-shape-started 23-verify-pr-amendment; do
  [ ! -e "$ROOT/test/acceptance/$t.test.sh" ] || fail "test/acceptance/$t.test.sh still exists"
done

fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
git -C "$ORIGIN" rev-parse -q --verify 'refs/tags/acceptance/5^{commit}' >/dev/null || fail "fx_lock_ref branch made no tag"
git -C "$ORIGIN" rev-parse -q --verify refs/heads/acceptance/5 >/dev/null && fail "fx_lock_ref branch made a branch"

( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  FX_LOCK=branch fx_pr 7 9
  git -C "$ORIGIN" rev-parse -q --verify 'refs/tags/acceptance/7^{commit}' >/dev/null || fail "FX_LOCK=branch fx_pr made no tag"
  git -C "$ORIGIN" rev-parse -q --verify refs/heads/acceptance/7 >/dev/null && fail "FX_LOCK=branch fx_pr made a branch"
  true ) || exit 1
exit 0
