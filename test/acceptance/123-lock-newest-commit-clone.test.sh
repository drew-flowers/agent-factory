#!/usr/bin/env bash
# #123: Given a clone that holds only the newest commit of the default branch, when the script runs for a first
# lock that is on the base, then it makes the tag.
# A GitHub Actions checkout starts as such a clone. The cases: the lock is on the default branch's newest commit;
# the lock is on an older commit of it; and the issue has a milestone, so the clone holds no commit of the base.
# In that clone, the script still refuses a first lock that comes after a code commit.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
# newest_commit_run: run the lock workflow's script as fx_lock_workflow does, but in a clone of origin that holds
# only the newest commit of the default branch.
# shellcheck disable=SC2034
newest_commit_run() {
  python3 "$ROOT/test/lib/yamlsub.py" "$LOCK_WORKFLOW" > "$FX/lock-workflow.json" || fail "can't read $LOCK_WORKFLOW"
  jq -r '[.jobs[].steps[] | (.run // "") | select(test("GITHUB_EVENT_PATH"))] | .[0]' "$FX/lock-workflow.json" \
    > "$FX/lock-step.sh" || fail "can't read the workflow's script"
  RUNNER="$FX/runner"
  git clone -q --depth 1 "file://$(cd "$ORIGIN" && { pwd -W 2>/dev/null || pwd; })" "$RUNNER" 2>/dev/null \
    || fail "git clone --depth 1"
  [ "$(git -C "$RUNNER" rev-list --count --all)" = 1 ] || fail "setup: the clone holds more than one commit"
  [ "$(git -C "$RUNNER" rev-parse HEAD)" = "$(git -C "$ORIGIN" rev-parse HEAD)" ] \
    || fail "setup: the clone's commit isn't the default branch's newest"
  STATUS=0
  (cd "$RUNNER" && GITHUB_EVENT_PATH="$FX/event.json" GITHUB_REPOSITORY=o/r GH_TOKEN=fake bash "$FX/lock-step.sh") \
    > "$OUT" 2>&1 || STATUS=$?
}
# shellcheck disable=SC2034
RUN_LOCK=newest_commit_run
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    base_moves main
    case "$1" in
      newest) fx_issue_branch 5; tests_commit ;;
      older) fx_issue_branch 5; tests_commit; base_moves main; base_moves main ;;
      milestone)
        fx_branch milestone-2; base_moves milestone-2
        fx_issue_branch 5 milestone-2; in_milestone 2; tests_commit; base_moves milestone-2; base_moves main ;;
      after-code) fx_issue_branch 5; code_commit a; tests_commit ;;
    esac
    ask_lock
    if [ "$1" = after-code ]; then expect_refused; else expect_locked acceptance/5; fi
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in newest older milestone after-code; do run_case "$c"; done
exit 0
