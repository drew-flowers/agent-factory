#!/usr/bin/env bash
# #139: The branch's first commit changes code. The lock commit is on the base and changes only tests. A later
# branch commit cherry-picks those tests. When the gate runs on the PR, then it gives an order refusal.
# The cases: the trunk as the base, with a plain tag and with an annotated one, more code after the tests, and a
# milestone's branch as the base. The gate doesn't merge the PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/139-lib.sh"
run_case() { # <name> <base> <tag kind>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    [ "$2" = main ] || milestone_base 2
    fx_issue_branch 5 "$2"
    echo "code first" > "$WORK/app.txt"
    fx_commit_here "Implement #5"
    g push -q -u origin "$BRANCH"
    lock_on_base "$2" "$3"
    g switch -q "$BRANCH"
    g cherry-pick "$LOCK"
    [ "$1" != more-code ] || { echo "more code" >> "$WORK/app.txt"; fx_commit_here "More for #5"; }
    fx_pr_open 5 9 "$2"
    [ "$2" = main ] || in_milestone 2
    first="$(first_commit "$2")"
    [ "$first" != "$LOCK" ] || fail "setup: the first commit is the lock commit"
    git -C "$WORK" diff --quiet "$first^" "$first" -- test || fail "setup: the first commit changes the tests"
    git -C "$WORK" merge-base --is-ancestor "$LOCK" "$HEAD_SHA" && fail "setup: the lock commit is on the branch"
    git -C "$WORK" diff --quiet "$LOCK" "$HEAD_SHA" -- test || fail "setup: the head's tests aren't the locked ones"

    fx_gate 9 --dry-run
    expect_order_refusal
    grep -qF "locked before the code" "$OUT" && fail "setup: the lock commit isn't on the base"
    fx_gate 9
    expect_order_refusal
    state_is '.pulls["9"].merged == false'
  ) || { echo "case: $1" >&2; exit 1; }
}
run_case trunk-plain main plain
run_case trunk-annotated main annotated
run_case more-code main plain
run_case milestone milestone-2 plain
exit 0
