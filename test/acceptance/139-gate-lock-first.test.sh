#!/usr/bin/env bash
# #139: Given a branch whose first commit is the lock commit, when the gate runs on the PR, then it gives no order
# refusal. The cases: the trunk as the base, a plain tag and an annotated one, and a milestone's branch as the
# base. Nothing else is wrong with the PR, so the gate would merge it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/139-lib.sh"
run_case() { # <name> <base> <tag kind>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    [ "$2" = main ] || milestone_base 2
    fx_issue_branch 5 "$2"
    lock_on_base "$2" "$3"
    g switch -q -C "$BRANCH" "$LOCK"
    echo "the code" > "$WORK/app.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9 "$2"
    [ "$2" = main ] || in_milestone 2
    [ "$(first_commit "$2")" = "$LOCK" ] || fail "setup: the first commit isn't the lock commit"

    fx_gate 9 --dry-run
    expect_no_order_refusal "$2"
  ) || { echo "case: $1" >&2; exit 1; }
}
run_case trunk-plain main plain
run_case trunk-annotated main annotated
run_case milestone milestone-2 plain
exit 0
