#!/usr/bin/env bash
# #139: Given a branch whose first commit is the lock commit, rebased onto a newer base, when the gate runs on the
# PR, then it gives no order refusal. acceptance/5 still names the old commit.
# The cases: the trunk as the base, the base moving by one commit and by two, a base that changed a file that the
# PR's code also changes, and a milestone's branch as the base. The new head has a pass verdict of its own, so
# the gate would merge the PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/139-lib.sh"
run_case() { # <name> <base>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    [ "$2" = main ] || milestone_base 2
    fx_issue_branch 5 "$2"
    lock_on_base "$2" plain
    g switch -q -C "$BRANCH" "$LOCK"
    echo "a product, changed by #5" > "$WORK/README.md"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9 "$2"
    case "$1" in
      two-moves) base_moves "$2"; base_moves "$2" ;;
      same-file)
        fx_on "$2"
        echo "more of the product" >> "$WORK/README.md"
        fx_commit "$2" "Change README.md on $2" ;;
      *) base_moves "$2" ;;
    esac
    g switch -q "$BRANCH"
    if [ "$1" = same-file ]; then
      # The rebase stops at the code's conflict in README.md. The PR keeps its own README.md.
      git -C "$WORK" rebase -q "origin/$2" >/dev/null 2>&1
      echo "a product, changed by #5" > "$WORK/README.md"
      g add -A
      GIT_EDITOR=true git -C "$WORK" rebase --continue >/dev/null 2>&1 || fail "setup: rebase --continue"
    else
      g rebase -q "origin/$2"
    fi
    g push -q -f origin "$BRANCH"
    fx_pr_open 5 9 "$2"
    [ "$2" = main ] || in_milestone 2
    [ "$(fx_tag acceptance/5)" = "$LOCK" ] || fail "setup: acceptance/5 moved"
    git -C "$WORK" merge-base --is-ancestor "$LOCK" "$HEAD_SHA" && fail "setup: the rebase didn't rewrite the lock commit"
    git -C "$WORK" merge-base --is-ancestor "origin/$2" "$HEAD_SHA" || fail "setup: the branch isn't on the newer base"
    [ "$(git -C "$WORK" rev-list --count "origin/$2..$HEAD_SHA")" = 2 ] || fail "setup: the branch lost a commit"

    fx_gate 9 --dry-run
    expect_no_order_refusal "$2"
  ) || { echo "case: $1" >&2; exit 1; }
}
run_case trunk main
run_case two-moves main
run_case same-file main
run_case milestone milestone-2
exit 0
