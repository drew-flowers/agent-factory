#!/usr/bin/env bash
# #123: Given a `factory-lock:` comment for a first lock whose commit comes after a code commit on the issue
# branch, when the lock workflow's script runs, then it makes no tag. It replies with a comment that starts
# "factory-lock refused:" and tells the builder to start the branch again from the base.
# The lock's commit changes only tests, so only its place refuses it. The cases: one code commit before the tests,
# two code commits, and two for an issue with a milestone. In the first of those, the branch starts on the
# milestone's branch. In the second, it starts on a commit of the trunk that the milestone's branch lacks, so that
# commit is on the issue branch and not on the base.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
run_case() { # <name> <base>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_branch milestone-2
    case "$1" in
      one) fx_issue_branch 5; code_commit a ;;
      two) fx_issue_branch 5; code_commit a; code_commit b ;;
      milestone) fx_issue_branch 5 milestone-2; in_milestone 2; code_commit a ;;
      trunk-commit) base_moves main; fx_issue_branch 5 main; in_milestone 2 ;;
    esac
    tests_commit
    ask_lock
    expect_refused
    expect_start_again "$REFUSAL" "$2"
  ) || { echo "case: $1" >&2; exit 1; }
}
run_case one main
run_case two main
run_case milestone milestone-2
run_case trunk-commit milestone-2
exit 0
