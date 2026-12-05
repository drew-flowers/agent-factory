#!/usr/bin/env bash
# #122: Given a pass verdict for the head that names acceptance/<N>, and a lock acceptance/<N>.1 on origin, when the
# gate runs, then it exits 1 with "- the verdict judged acceptance/<N>, and acceptance/<N>.1 is newer: run
# verify-pr".
# Each PR is otherwise ready, so that is the gate's one reason.
source "$(dirname "$0")/../lib/factory.sh"
reason="- the verdict judged acceptance/5, and acceptance/5.1 is newer: run verify-pr"

# The lab's F2: the PR's head changed a locked test, and the verdict passed that head. Then the head got an
# amendment lock, made on origin alone, as the lock workflow makes it. The verifier never judged that amendment.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 1 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  fx_write_test 5 'exit 0 # changed to fit the code'
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_verdicts 9 "factory-verdict: pass $HEAD_SHA acceptance/5"
  git -C "$WORK" push -q origin "$HEAD_SHA:refs/tags/acceptance/5.1" 2>/dev/null || fail "setup: push acceptance/5.1"
  fx_gate 9 --dry-run
  expect_one_refusal "$reason"
  fx_gate 9
  expect_one_refusal "$reason"
  state_is '.pulls["9"].merged == false'
) || { echo "case: an amendment lock at the head, made after the verdict" >&2; exit 1; }

# The amendment is a commit of its own, before the code, and the PR's tests are the amendment's.
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/122-lib.sh"
  locked_pr 1
  fx_verdicts 9 "factory-verdict: pass $HEAD_SHA acceptance/5"
  fx_gate 9 --dry-run
  expect_one_refusal "$reason"
) || { echo "case: an amendment in a commit of its own" >&2; exit 1; }

# With two amendments, a verdict that names the first lock or the first amendment is refused too.
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/122-lib.sh"
  locked_pr 2
  for lock in acceptance/5 acceptance/5.1; do
    fx_verdicts 9 "factory-verdict: pass $HEAD_SHA $lock"
    refused
  done
) || { echo "case: two amendments, and the verdict names an older lock" >&2; exit 1; }
exit 0
