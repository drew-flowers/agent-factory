#!/usr/bin/env bash
# #123: Given an issue branch that has a commit that the base lacks, and no lock, when `lock-tests.sh` runs, then
# it exits 1 before it commits or pushes anything. Its output tells the builder to start the branch again from
# the base.
# "Before it commits or pushes anything": the branch's head and every ref on origin stay as they were, and issue 5
# gets no comment. The commit that the base lacks is a code commit, pushed or not, or a commit of tests made by
# hand. Or the issue has a milestone, and the commit is one of the trunk's that the milestone's branch lacks.
# A branch with no commit of its own locks, when the base has later commits and when the issue has a milestone.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
run_case() { # <name> <base> refuses|locks
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_branch milestone-2
    case "$1" in
      code) fx_issue_branch 5; code_commit a ;;
      pushed-code) fx_issue_branch 5; code_commit a; g push -q origin "$BRANCH" ;;
      tests-by-hand) fx_issue_branch 5; tests_commit "made by hand" Hand-made ;;
      trunk-commit) base_moves main; fx_issue_branch 5 main; in_milestone 2 ;;
      base-moved) fx_issue_branch 5; base_moves main ;;
      milestone) base_moves milestone-2; fx_issue_branch 5 milestone-2; in_milestone 2; base_moves milestone-2 ;;
    esac
    fx_write_test 5 'exit 0 # new'
    head="$(git -C "$WORK" rev-parse HEAD)"; refs="$(git -C "$ORIGIN" for-each-ref)"
    fx_lock
    if [ "$3" = locks ]; then
      expect_status 0
      expect_line "locked: acceptance/5"
    else
      expect_status 1
      [ "$(git -C "$WORK" rev-parse HEAD)" = "$head" ] || fail "lock-tests.sh made a commit"
      [ "$(git -C "$ORIGIN" for-each-ref)" = "$refs" ] || fail "lock-tests.sh pushed: $(git -C "$ORIGIN" for-each-ref)"
      [ -z "$(fx_comments 5)" ] || fail "lock-tests.sh posted: $(fx_comments 5)"
      expect_start_again "$(cat "$OUT")" "$2"
    fi
  ) || { echo "case: $1" >&2; exit 1; }
}
run_case code main refuses
run_case pushed-code main refuses
run_case tests-by-hand main refuses
run_case trunk-commit milestone-2 refuses
run_case base-moved main locks
run_case milestone milestone-2 locks
exit 0
