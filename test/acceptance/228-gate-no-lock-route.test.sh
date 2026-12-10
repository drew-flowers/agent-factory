#!/usr/bin/env bash
# #228: Given an issue labelled factory:no-lock, with no lock tag on origin, and a PR that changes only Markdown
# files and files in EVALS_DIR, then the gate takes the PR by the route for an issue with no lock:
# - Into a milestone branch, with a verdict "factory-verdict: pass <head> none", and the check and CI pass: it
#   merges the PR and flags "issue #N has no locked tests". The PR changes README.md and notes/guide.md and adds
#   evals/new.json. Other cases: a PR that changes only Markdown, one that changes only evals, one that removes a
#   Markdown file and an eval, a passing CI run on the head, and lock tags of other issues on origin, which aren't
#   locks of issue 5.
# - Into the trunk, with the same verdict: it prints "GATE: NEEDS OWNER" with the one reason "issue #N has no locked
#   tests". AUTO_MERGE is on and the issue is risk:low. The PR doesn't merge, with --dry-run or without.
# - An issue without the label factory:no-lock, and with no lock: it refuses as it does for any PR,
#   "- no acceptance tests locked (acceptance/<N> is missing)". With a verdict that names acceptance/5, that is the
#   one reason. With a verdict that names none, it's one of the reasons. The cases: no label but risk:low and
#   factory:review, and labels that are near factory:no-lock but aren't it.
# - A verdict that names acceptance/<N>: the gate refuses it. Into the trunk, where a verdict that names none sends
#   the PR to the owner. The gate exits 1 for a verdict that names acceptance/5, and for others that aren't "none":
#   an amendment's name, "none" in other cases, words after it, and no lock at all. A pass verdict for an earlier
#   head with the same patch counts when it names none, and not when it names acceptance/5.
# - A verdict "human <head> none", into a milestone branch: it merges the PR and also flags "verifier says this
#   needs a person". A verdict "fail <head> none": it refuses with "verifier said: fail", the one reason, into the
#   milestone branch and into the trunk with AUTO_MERGE on.
# - A lock tag of the issue on origin: the rules of the lock apply. A verdict that names none is refused, as a
#   verdict for a lock that isn't the newest, with the one reason "the verdict judged none, and <newest lock> is
#   newer: run verify-pr". Into the trunk with AUTO_MERGE on, and the issue is risk:low. The cases: a PR with locked
#   tests, whose newest lock is acceptance/5 or acceptance/5.1, which would merge on a verdict that names that lock,
#   and gives no reason about an issue with no lock. And the PR that changes only Markdown and evals, with a verdict
#   that names none, where origin has a lock tag of the issue that the PR doesn't build on: acceptance/5 at the
#   trunk's head, only acceptance/5.1 at the trunk's head, or acceptance/5 at a blob. The gate refuses it.
# The saved fixtures, from 228-lib.sh: "trunk", the PR into main with AUTO_MERGE on; "milestone", the PR into
# milestone-2 with AUTO_MERGE off; "ms-branch", that PR's branch before nolock_open; "on", the repo of "trunk"
# before its branch; and "empty", no repo, for the cases that build their own. The verdict cases into the trunk
# start with the check that a verdict that names none sends the PR to the owner: that is the trunk case's first run,
# on the same fixture, so it runs once.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/122-lib.sh"
source "$(dirname "$0")/228-lib.sh"

fx_save empty
nolock_repo on
fx_save on
nolock_branch main
nolock_open main
TRUNK_SHA="$HEAD_SHA"
fx_save trunk
fx_restore empty
nolock_repo off
nolock_branch milestone-2
fx_save ms-branch
nolock_open milestone-2
MS_SHA="$HEAD_SHA"
fx_save milestone

# milestone_case <name> <setup>: <setup> runs in the clone on the issue branch, after nolock_branch's changes.
milestone_case() {
  ( fx_restore ms-branch
    (cd "$WORK" && eval "$2") || fail "setup: $2"
    nolock_open milestone-2
    fx_gate 9
    expect_flags "- issue #5 has no locked tests"
  ) || { echo "in the case: $1" >&2; exit 1; }
}
( fx_restore milestone
  fx_gate 9
  expect_flags "- issue #5 has no locked tests"
) || { echo "in the case: Markdown and evals" >&2; exit 1; }
milestone_case "Markdown only" 'rm evals/new.json'
milestone_case "evals only" 'git checkout -q -- README.md notes/guide.md'
milestone_case "removes Markdown and an eval" 'git rm -q -f notes/guide.md evals/old.json'
milestone_case "other issues' lock tags" '
  for t in acceptance/50 acceptance/6 acceptance/15 acceptance/5x acceptance/05; do
    git push -q origin "origin/main:refs/tags/$t" 2>/dev/null || exit 1
  done'
( fx_restore milestone
  fx_check_runs "$MS_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"}]'
  fx_gate 9
  expect_flags "- issue #5 has no locked tests"
) || { echo "in the case: CI passed on the head" >&2; exit 1; }

( fx_restore trunk
  fx_gate 9 --dry-run
  expect_one_owner_reason "- issue #5 has no locked tests"
  fx_gate 9
  expect_one_owner_reason "- issue #5 has no locked tests"
  state_is '.pulls["9"].merged == false'
) || { echo "in the case: into the trunk" >&2; exit 1; }

for label in "" factory:no-locks factory:no-lock-x no-lock "factory:no lock" factory:nolock "factory:no-lock " \
             " factory:no-lock" factory:no-lock.; do
  ( fx_restore trunk
    if [ -n "$label" ]; then nolock_labels risk:low factory:review "$label"; else nolock_labels risk:low factory:review; fi
    fx_verdicts 9 "factory-verdict: pass $TRUNK_SHA acceptance/5"
    fx_gate 9 --dry-run
    expect_one_refusal "- no acceptance tests locked (acceptance/5 is missing)"
    fx_verdicts 9 "factory-verdict: pass $TRUNK_SHA none"
    fx_gate 9
    expect_refused
    expect_line "- no acceptance tests locked (acceptance/5 is missing)"
  ) || { echo "in the case: the label '$label'" >&2; exit 1; }
done

# needs_owner: the gate exits 2 with the one reason for an issue with no lock.
needs_owner() {
  fx_gate 9 --dry-run
  expect_one_owner_reason "- issue #5 has no locked tests"
}
( fx_restore trunk
  HEAD_SHA="$TRUNK_SHA"
  for lock in acceptance/5 acceptance/5.1 None NONE "none x" none. "none/acceptance/5" ""; do
    fx_verdicts 9 "factory-verdict: pass $HEAD_SHA $lock"
    fx_gate 9 --dry-run
    [ "$STATUS" = 1 ] || fail "the verdict names '$lock': expected exit status 1, got $STATUS"
    expect_line "GATE: NOT READY"
  done
  fx_gate 9
  expect_refused

  # The same patch at another commit: the branch's commit made again with another message.
  old="$HEAD_SHA"
  g switch -q "$BRANCH"
  g commit -q --amend -m "Change the prose for #5, again"
  g push -q -f origin "$BRANCH"
  fx_pr_open 5 9 main
  fx_state '.issues["5"].labels = [{name: "risk:low"}, {name: "factory:review"}, {name: "factory:no-lock"}]'
  [ "$HEAD_SHA" != "$old" ] || fail "setup: the new head is the old one"
  fx_verdicts 9 "factory-verdict: pass $old none"
  needs_owner
  fx_verdicts 9 "factory-verdict: pass $old acceptance/5"
  fx_gate 9 --dry-run
  expect_status 1
) || { echo "in the case: verdicts that name a lock" >&2; exit 1; }

( fx_restore milestone
  fx_verdicts 9 "factory-verdict: human $MS_SHA none"
  fx_gate 9
  expect_flags "- issue #5 has no locked tests" "- verifier says this needs a person"
) || { echo "in the case: a human verdict" >&2; exit 1; }
# fail_verdict: the PR, with a fail verdict, is refused with --dry-run and for real.
fail_verdict() {
  fx_gate 9 --dry-run
  expect_one_refusal "- verifier said: fail"
  fx_gate 9
  expect_one_refusal "- verifier said: fail"
  state_is '.pulls["9"].merged == false'
}
( fx_restore on
  nolock_branch milestone-2
  nolock_open milestone-2 fail
  fail_verdict
) || { echo "in the case: a fail verdict, into milestone-2" >&2; exit 1; }
( fx_restore trunk
  fx_verdicts 9 "factory-verdict: fail $TRUNK_SHA none"
  fail_verdict
) || { echo "in the case: a fail verdict, into main" >&2; exit 1; }

# locked_case <amendments>: a PR with locked tests for issue 5, labelled factory:no-lock, and <amendments>
# amendments.
locked_case() {
  ( fx_restore empty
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

# prose_case <name> <setup>: the PR into the trunk, after <setup> runs in the clone and makes a lock tag of issue
# 5 on origin.
prose_case() {
  ( fx_restore trunk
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
