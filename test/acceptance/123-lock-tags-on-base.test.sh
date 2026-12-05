#!/usr/bin/env bash
# #123: Given a `factory-lock:` comment for a first lock that is on the base, when the script runs, then it makes
# the tag. This holds when the base has later commits that the issue branch lacks, and when the issue has a
# milestone.
# In the milestone case, the milestone's branch has a commit that the trunk lacks, before the issue branch starts,
# and a later one. Also: a trunk that BASE_BRANCH names, which has commits that the default branch lacks, and an
# ACCEPTANCE_DIR that the config sets to another folder. The script that makes these tags has the rule: it refuses
# the plain case's lock when a code commit comes before it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    if [ "$1" = trunk-setting ]; then fx_develop_repo; else fx_repo main on; fi
    case "$1" in
      plain) fx_issue_branch 5; tests_commit ;;
      base-moved) fx_issue_branch 5; tests_commit; base_moves main; base_moves main ;;
      milestone)
        fx_branch milestone-2; base_moves milestone-2
        fx_issue_branch 5 milestone-2; in_milestone 2; tests_commit; base_moves milestone-2 ;;
      trunk-setting) fx_issue_branch 5 develop; tests_commit ;;
      other-dir)
        fx_set main ACCEPTANCE_DIR spec/locked
        fx_issue_branch 5
        mkdir -p "$WORK/spec/locked/deep"; echo 'exit 0' > "$WORK/spec/locked/deep/5.test.sh"
        fx_commit_here "Add acceptance tests for #5" ;;
      after-code) fx_issue_branch 5; code_commit a; tests_commit ;;
    esac
    ask_lock
    if [ "$1" = after-code ]; then expect_refused; else expect_locked acceptance/5; fi
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in plain base-moved milestone trunk-setting other-dir after-code; do run_case "$c"; done
exit 0
