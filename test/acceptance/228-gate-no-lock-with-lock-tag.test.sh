#!/usr/bin/env bash
# #228: Given an issue labelled factory:no-lock with a lock tag on origin, then the rules of the lock apply. A
# verdict that names none is refused, as a verdict for a lock that isn't the newest.
# "As a verdict for a lock that isn't the newest": the one reason is the gate's reason for a verdict that names an
# older lock, "the verdict judged none, and <newest lock> is newer: run verify-pr". Every case is into the trunk
# with AUTO_MERGE on, and the issue is risk:low.
# Cases:
# - A PR with locked tests, whose newest lock is acceptance/5 or acceptance/5.1. It would merge on a verdict that
#   names that lock, and gives no reason about an issue with no lock.
# - A PR that changes only Markdown and evals, with a verdict that names none, where origin has a lock tag of the
#   issue that the PR doesn't build on: acceptance/5 at the trunk's head, only acceptance/5.1 at the trunk's head,
#   or acceptance/5 at a blob. The gate refuses it.
source "$(dirname "$0")/../lib/factory.sh"

# locked_case <amendments>: a PR with locked tests for issue 5, labelled factory:no-lock, and <amendments>
# amendments.
locked_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/122-lib.sh"
    source "$(dirname "$0")/228-lib.sh"
    locked_pr "$1"
    nolock_labels risk:low factory:review factory:no-lock
    newest="$(fx_newest_lock 5)"
    fx_verdicts 9 "factory-verdict: pass $HEAD_SHA $newest"
    would_merge
    ! grep -qi 'no locked tests' "$OUT" || fail "the gate gave a reason about an issue with no lock"
    fx_verdicts 9 "factory-verdict: pass $HEAD_SHA none"
    fx_gate 9 --dry-run
    expect_one_refusal "- the verdict judged none, and $newest is newer: run verify-pr"
    fx_gate 9
    expect_one_refusal "- the verdict judged none, and $newest is newer: run verify-pr"
    state_is '.pulls["9"].merged == false'
  ) || { echo "in the case: locked tests with $1 amendments" >&2; exit 1; }
}
locked_case 0
locked_case 1

# prose_case <name> <setup>: the PR of the other #228 tests, into the trunk, after <setup> runs in the clone and
# makes a lock tag of issue 5 on origin.
prose_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/228-lib.sh"
    nolock_repo on
    nolock_branch main
    nolock_open main
    (cd "$WORK" && eval "$2") || fail "setup: $2"
    fx_gate 9 --dry-run
    expect_status 1
    expect_line "GATE: NOT READY"
    fx_gate 9
    expect_refused
  ) || { echo "in the case: $1" >&2; exit 1; }
}
prose_case "acceptance/5 at the trunk's head" 'git push -q origin "origin/main:refs/tags/acceptance/5" 2>/dev/null'
prose_case "only acceptance/5.1, at the trunk's head" 'git push -q origin "origin/main:refs/tags/acceptance/5.1" 2>/dev/null'
prose_case "acceptance/5 at a blob" \
  'git push -q origin "$(echo blob | git hash-object -w --stdin):refs/tags/acceptance/5" 2>/dev/null'
exit 0
