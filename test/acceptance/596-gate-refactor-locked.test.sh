#!/usr/bin/env bash
# #596: an issue with the label factory:refactor and a lock tag on origin has the rules of the lock: it merges as any
# locked issue does, with no refactor flag, and it can't change another test or name the lock none.
source "$(dirname "$0")/596-lib.sh"
rf_repo
gc_lock start
gc_at start-impl; gc_file "$T1" 'exit 0 # one, renamed'; gc_name other-test
gc_save

# locked <head>: PR 9 into milestone-2 for issue 5, with the lock tag and both labels, and the body naming T1.
locked() {
  gc_pr start start-lock "$1" milestone-2
  gc_labels risk:low factory:review factory:refactor
  fx_state --arg b "$(rf_body "$T1")" '.issues["5"].body = $b'
}

locked start-impl
fx_gate 9
rf_merged
! grep -q 'refactor' "$OUT" || fail "a locked issue got a refactor rule"

locked other-test
fx_gate 9
rf_refused "changes an acceptance test it doesn't own: $T1"

locked start-impl
fx_verdicts 9 "factory-verdict: pass $HEAD_SHA none"
fx_gate 9
rf_refused "acceptance/5 is newer"
exit 0
