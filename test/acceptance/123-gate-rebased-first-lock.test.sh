#!/usr/bin/env bash
# #123: Given a PR whose first lock is on the base, and whose branch was then rebased onto a later commit of the
# base, when the gate runs, then this rule doesn't refuse it.
# "This rule" is the one that refuses a PR whose tests weren't locked before the code. The gate would merge the
# PR, into the trunk, and into a milestone's branch that has commits that the trunk lacks. The rule still holds
# after a rebase: the gate refuses a rebased PR whose first lock came after a code commit.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
run_case() { # <name> <base>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    case "$1" in
      trunk) fx_pr 5 9 ;;
      milestone) fx_branch milestone-2; base_moves milestone-2; fx_pr 5 9 milestone-2 ;;
      after-code)
        fx_issue_branch 5; code_commit a; tests_commit; fx_lock_ref tag acceptance/5; code_commit b
        fx_pr_open 5 9 ;;
    esac
    g switch -q "$BRANCH"
    rebase_pr "$2"
    [ "$1" != milestone ] || in_milestone 2
    fx_gate 9 --dry-run
    if [ "$1" = after-code ]; then
      expect_not_before_code
    else
      grep -F "locked before the code" "$OUT" && fail "the rule refused a first lock that is on the base"
      expect_status 0
      expect_line "GATE: WOULD MERGE into $2"
    fi
  ) || { echo "case: $1" >&2; exit 1; }
}
run_case trunk main
run_case milestone milestone-2
run_case after-code main
exit 0
