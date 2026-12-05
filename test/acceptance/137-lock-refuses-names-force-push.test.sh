#!/usr/bin/env bash
# #137: Given a branch with a code commit that the base lacks, when `lock-tests.sh <N>` refuses a first lock, then
# its output names `--force-with-lease` and the branch.
# "Names both": one line of the output holds --force-with-lease and the branch's name. The cases: a code commit
# with new tests not yet committed, the same with the code pushed, an issue in milestone 2 with code on its
# branch, a lock commit made after code, and a lock commit that also changes code.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/137-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_branch milestone-2
    case "$1" in
      code) fx_issue_branch 5; code_commit a; fx_write_test 5 'exit 0 # new' ;;
      pushed-code) fx_issue_branch 5; code_commit a; g push -q origin "$BRANCH"; fx_write_test 5 'exit 0 # new' ;;
      milestone) fx_issue_branch 5 milestone-2; in_milestone 2; code_commit a; fx_write_test 5 'exit 0 # new' ;;
      lock-after-code) fx_issue_branch 5; code_commit a; tests_commit ;;
      lock-with-code) fx_issue_branch 5; echo "code: a" > "$WORK/a.txt"; tests_commit ;;
    esac
    fx_lock 5
    expect_status 1
    [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "a lock tag exists: $(git -C "$ORIGIN" tag -l)"
    expect_force_push
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in code pushed-code milestone lock-after-code lock-with-code; do run_case "$c"; done
exit 0
