#!/usr/bin/env bash
# #139: Given a branch whose first commit is the lock commit, with a later commit that merges the base into the
# branch, when the gate runs on the PR, then it gives no order refusal.
# The cases: the trunk as the base, a base that moved by two commits, a merge followed by more code, and a
# milestone's branch as the base. The head has a pass verdict, so the gate would merge the PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/139-lib.sh"
run_case() { # <name> <base>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    [ "$2" = main ] || milestone_base 2
    fx_issue_branch 5 "$2"
    lock_on_base "$2" plain
    g switch -q -C "$BRANCH" "$LOCK"
    echo "the code" > "$WORK/app.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9 "$2"
    base_moves "$2"
    [ "$1" != two-moves ] || base_moves "$2"
    g switch -q "$BRANCH"
    g merge -q --no-ff --no-edit "origin/$2"
    [ "$1" != more-code ] || { echo "more code" >> "$WORK/app.txt"; fx_commit_here "More for #5"; }
    fx_pr_open 5 9 "$2"
    [ "$2" = main ] || in_milestone 2
    git -C "$WORK" merge-base --is-ancestor "$LOCK" "$HEAD_SHA" || fail "setup: the lock commit isn't on the branch"
    [ -n "$(git -C "$WORK" rev-list --merges "origin/$2..$HEAD_SHA")" ] || fail "setup: the branch has no merge"
    [ "$(first_commit "$2")" = "$LOCK" ] || fail "setup: the first commit isn't the lock commit"

    fx_gate 9 --dry-run
    expect_no_order_refusal "$2"
  ) || { echo "case: $1" >&2; exit 1; }
}
run_case trunk main
run_case two-moves main
run_case more-code main
run_case milestone milestone-2
exit 0
