#!/usr/bin/env bash
# #23: Given amendments .1, .2 and .3 of acceptance/<N>, each as a branch, a tag or both, when the gate runs,
# then it exits 1 with "- acceptance tests amended more than twice: escalate".
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <kind of .1> <kind of .2> <kind of .3>, each tag, branch or both
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    fx_write_test 5 'exit 0 # first lock'
    fx_commit_here "Add acceptance tests for #5"
    fx_lock_ref branch acceptance/5
    k=0
    for kind in "$@"; do
      k=$((k + 1))
      fx_write_test 5 "exit 0 # amendment $k"
      fx_commit_here "Amend acceptance tests for #5"
      case "$kind" in
        tag|branch) fx_lock_ref "$kind" "acceptance/5.$k" ;;
        both) fx_lock_ref tag "acceptance/5.$k"; fx_lock_ref branch "acceptance/5.$k" ;;
      esac
    done
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    fx_gate 9 --dry-run
    expect_status 1
    expect_line "- acceptance tests amended more than twice: escalate"
  ) || { echo "with amendments: $*" >&2; exit 1; }
}
run_case branch branch branch
run_case tag branch both
run_case both tag branch
