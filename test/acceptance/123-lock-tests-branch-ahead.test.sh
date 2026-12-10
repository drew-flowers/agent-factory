#!/usr/bin/env bash
# #123, #137: Given an issue branch that has a commit that the base lacks, and no lock, when `lock-tests.sh` runs,
# then it exits 1 before it commits or pushes anything. Its output tells the builder to start the branch again from
# the base, and one line of it names `--force-with-lease` and the branch.
# "Before it commits or pushes anything": the branch's head and every ref on origin stay as they were, and issue 5
# gets no comment. The commit that the base lacks is a code commit, pushed or not, or a commit of tests made by
# hand. Or the issue has a milestone, and the commit is one of the trunk's that the milestone's branch lacks.
# A branch with no commit of its own locks, when the base has later commits and when the issue has a milestone.
# #137's cases, where the refusal names the force push and no lock tag exists: a code commit with new tests not yet
# committed, the same with the code pushed, an issue in milestone 2 with code on its branch, a lock commit made
# after code, and a lock commit that also changes code. "Names both": one line of the output holds
# --force-with-lease and the branch's name. The first two are the same input as #123's cases code and pushed-code,
# so each runs once, with the checks of both issues. lock-tests.sh reads no issue argument, so `lock-tests.sh 5`
# and `lock-tests.sh` are the same run.
# Each case starts from the saved fixture "repo": a repo with AUTO_MERGE on and a branch milestone-2.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/137-lib.sh"

# run_case <name> <base> <checks>: make the case's branch from the fixture, and run lock-tests.sh. <checks> is
# locks, or one or both of refuses (#123's checks) and force-push (#137's checks).
run_case() {
  fx_restore repo
  case "$1" in
    code) fx_issue_branch 5; code_commit a ;;
    pushed-code) fx_issue_branch 5; code_commit a; g push -q origin "$BRANCH" ;;
    tests-by-hand) fx_issue_branch 5; tests_commit "made by hand" Hand-made ;;
    trunk-commit) base_moves main; fx_issue_branch 5 main; in_milestone 2 ;;
    base-moved) fx_issue_branch 5; base_moves main ;;
    milestone) base_moves milestone-2; fx_issue_branch 5 milestone-2; in_milestone 2; base_moves milestone-2 ;;
    milestone-code) fx_issue_branch 5 milestone-2; in_milestone 2; code_commit a ;;
    lock-after-code) fx_issue_branch 5; code_commit a; tests_commit ;;
    lock-with-code) fx_issue_branch 5; echo "code: a" > "$WORK/a.txt"; tests_commit ;;
  esac
  case "$1" in lock-*) ;; *) fx_write_test 5 'exit 0 # new' ;; esac
  head="$(git -C "$WORK" rev-parse HEAD)"; refs="$(git -C "$ORIGIN" for-each-ref)"
  fx_lock
  case "$3" in
    locks)
      expect_status 0
      expect_line "locked: acceptance/5" ;;
    *)
      expect_status 1 ;;
  esac
  case " $3 " in
    *" refuses "*)
      [ "$(git -C "$WORK" rev-parse HEAD)" = "$head" ] || fail "lock-tests.sh made a commit"
      [ "$(git -C "$ORIGIN" for-each-ref)" = "$refs" ] || fail "lock-tests.sh pushed: $(git -C "$ORIGIN" for-each-ref)"
      [ -z "$(fx_comments 5)" ] || fail "lock-tests.sh posted: $(fx_comments 5)"
      expect_start_again "$(cat "$OUT")" "$2" ;;
  esac
  case " $3 " in
    *" force-push "*)
      [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "a lock tag exists: $(git -C "$ORIGIN" tag -l)"
      expect_force_push ;;
  esac
}

fx_repo main on
fx_branch milestone-2
fx_save repo

( run_case code main "refuses force-push" ) || { echo "case: code" >&2; exit 1; }
( run_case pushed-code main "refuses force-push" ) || { echo "case: pushed-code" >&2; exit 1; }
( run_case tests-by-hand main refuses ) || { echo "case: tests-by-hand" >&2; exit 1; }
( run_case trunk-commit milestone-2 refuses ) || { echo "case: trunk-commit" >&2; exit 1; }
( run_case base-moved main locks ) || { echo "case: base-moved" >&2; exit 1; }
( run_case milestone milestone-2 locks ) || { echo "case: milestone" >&2; exit 1; }
( run_case milestone-code milestone-2 force-push ) || { echo "case: milestone with code (#137)" >&2; exit 1; }
( run_case lock-after-code main force-push ) || { echo "case: lock-after-code" >&2; exit 1; }
( run_case lock-with-code main force-push ) || { echo "case: lock-with-code" >&2; exit 1; }
exit 0
