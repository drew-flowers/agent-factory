#!/usr/bin/env bash
# #626: the messages at the limit of amendments, and of the test-lock hook for a wrong criterion, send the builder
# to step 7 of work-issue, as the step that says when to escalate.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_locked_checkout 5

fx_hook Write "test/acceptance/5.test.sh"
grep -i 'criteri' "$OUT" | grep -i 'step 7' | grep -F 'work-issue' | grep -qi 'when to escalate' \
  || fail "the hook doesn't send a wrong criterion to step 7 of work-issue, which says when to escalate"

g push -q origin issue-5-change
for tag in acceptance/5 acceptance/5.1 acceptance/5.2; do git -C "$ORIGIN" tag "$tag" issue-5-change; done
fx_lock --amend "the test is wrong"
grep -i 'step 7' "$OUT" | grep -F 'work-issue' | grep -qi 'when to escalate' \
  || fail "lock-tests.sh doesn't name step 7 of work-issue as the step that says when to escalate"
! grep -qF 'escalate instead' "$OUT" || fail "lock-tests.sh says 'escalate instead'"
exit 0
