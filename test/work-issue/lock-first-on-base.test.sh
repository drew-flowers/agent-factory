#!/usr/bin/env bash
# The rule that a first lock is on the base (#123), where the acceptance tests don't reach:
# - lock-tests.sh, on a rerun after a lock commit of its own that sits on a code commit, refuses before it pushes.
# - lock-tests.sh makes no commit when it can't read the issue, or when origin lacks the milestone's branch.
# - The lock workflow's script refuses, with no tag, when it can't read the issue, or when origin lacks the
#   milestone's branch. The reply names that branch.
# Each case starts from the saved fixture "branch": a repo with AUTO_MERGE on, and the clone on issue-5-change.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/123-lib.sh"
run_case() { # <name>
  fx_restore branch
  case "$1" in
    rerun) code_commit a; tests_commit ;;
    no-issue | workflow-no-issue) export FAKE_GH_FAIL='^GET .*/issues/5$' ;;
    no-branch | workflow-no-branch) in_milestone 7 ;;
  esac
  case "$1" in
    workflow-*)
      tests_commit
      ask_lock
      expect_refused
      [ "$1" != workflow-no-branch ] || grep -qF milestone-7 <<<"$REFUSAL" || fail "the reply doesn't name milestone-7"
      exit 0 ;;
    rerun) want="start the branch again from main" ;;
    no-issue) fx_write_test 5 'exit 0'; want="can't read issue #5" ;;
    no-branch) fx_write_test 5 'exit 0'; want="milestone-7" ;;
  esac
  head="$(git -C "$WORK" rev-parse HEAD)"
  fx_lock
  expect_status 1
  grep -qiF -- "$want" "$OUT" || fail "the output doesn't contain: $want"
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$head" ] || fail "lock-tests.sh made a commit"
  fx_has_branch "$BRANCH" && fail "lock-tests.sh pushed $BRANCH"
  [ -z "$(fx_comments 5)" ] || fail "lock-tests.sh posted: $(fx_comments 5)"
}
fx_repo main on
fx_issue_branch 5
fx_save branch
for c in rerun no-issue no-branch workflow-no-issue workflow-no-branch; do
  ( run_case "$c" ) || { echo "case: $c" >&2; exit 1; }
done
exit 0
