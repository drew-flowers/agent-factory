#!/usr/bin/env bash
# #123, #139: Given a PR for issue 5, when the gate runs, then it accepts only a branch whose first commit is the
# first lock, made on the base before any code:
# - #123: a PR whose tag acceptance/<N> is on origin at a commit that comes after a code commit: the gate exits 1
#   with a line that says the tests weren't locked before the code. Someone made the tag by hand, as a plain tag or
#   an annotated one. Nothing else is wrong with the PR, so the line is the gate's one reason, and the gate doesn't
#   merge the PR. Also: a first lock on top of the base whose one commit holds the code with the tests, which isn't
#   on the base either.
# - #139: a branch whose first commit is the lock commit: no order refusal. The cases: the trunk as the base, a
#   plain tag and an annotated one, and a milestone's branch as the base. Nothing else is wrong with the PR, so the
#   gate would merge it.
# - #139: the branch's first commit changes code. The lock commit is on the base and changes only tests. A later
#   branch commit cherry-picks those tests: an order refusal. The cases: the trunk as the base, with a plain tag and
#   with an annotated one, more code after the tests, and a milestone's branch as the base. The gate doesn't merge
#   the PR.
# - #139: a branch whose first commit is the lock commit, with a later commit that merges the base into the branch:
#   no order refusal. The cases: the trunk as the base, a base that moved by two commits, a merge followed by more
#   code, and a milestone's branch as the base. The head has a pass verdict, so the gate would merge the PR.
# - #139: a branch whose first commit is the lock commit, rebased onto a newer base: no order refusal, and
#   acceptance/5 still names the old commit. The cases: the trunk as the base, the base moving by one commit and by
#   two, a base that changed a file that the PR's code also changes, and a milestone's branch as the base. The new
#   head has a pass verdict of its own, so the gate would merge the PR.
# - #139: a branch whose first commit changes the lock commit's test files, but with other content: the gate
#   refuses. The lock commit is on the base and changes only tests. A later branch commit makes the tests the locked
#   ones, so nothing else is wrong with the PR. The first commit's other content: the tests with code beside them, a
#   line with a trailing space, a line ending in CRLF, no newline at the end, another comment, a NUL byte followed by
#   other bytes than the lock's, and an extra file beside the tests. The gate doesn't merge the PR.
# Each case starts from one of two saved fixtures: "main", a repo with AUTO_MERGE on, and "milestone-2", that repo
# with the branch milestone-2 from 139-lib.sh's milestone_base 2.
# 139-lib.sh is sourced after 123-lib.sh, so the #139 cases get its base_moves and in_milestone, as they did. The
# #123 cases use only code_commit, tests_commit and expect_not_before_code, which 139-lib.sh doesn't have.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/139-lib.sh"

fx_repo main on
fx_save main
milestone_base 2
fx_save milestone-2

# lock_after_code <name>: #123's case <name>.
lock_after_code() {
  ( fx_restore main
    fx_issue_branch 5
    case "$1" in
      after-code-plain | after-code-annotated) code_commit a ;;
      with-code) echo "code: a" > "$WORK/a.txt" ;;
    esac
    tests_commit
    if [ "$1" = after-code-annotated ]; then
      fx_lock_ref tag acceptance/5
    else
      g push -q origin HEAD:refs/tags/acceptance/5
    fi
    code_commit b
    fx_pr_open 5 9
    fx_gate 9 --dry-run
    expect_not_before_code
    fx_gate 9
    expect_not_before_code
    state_is '.pulls["9"].merged == false'
  ) || { echo "case: lock after code, $1" >&2; exit 1; }
}
for c in after-code-plain after-code-annotated with-code; do lock_after_code "$c"; done

# lock_first <name> <base> <tag kind>: a branch whose first commit is the lock commit.
lock_first() {
  ( fx_restore "$2"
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
  ) || { echo "case: lock first, $1" >&2; exit 1; }
}
lock_first trunk-plain main plain
lock_first trunk-annotated main annotated
lock_first milestone milestone-2 plain

# code_first <name> <base> <tag kind>: the branch's first commit changes code.
code_first() {
  ( fx_restore "$2"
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
  ) || { echo "case: code first, $1" >&2; exit 1; }
}
code_first trunk-plain main plain
code_first trunk-annotated main annotated
code_first more-code main plain
code_first milestone milestone-2 plain

# base_merged <name> <base>: the lock commit first, and a later merge of the base into the branch.
base_merged() {
  ( fx_restore "$2"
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
  ) || { echo "case: base merged, $1" >&2; exit 1; }
}
base_merged trunk main
base_merged two-moves main
base_merged more-code main
base_merged milestone milestone-2

# rebased <name> <base>: the lock commit first, and the branch rebased onto a newer base.
rebased() {
  ( fx_restore "$2"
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
  ) || { echo "case: rebased, $1" >&2; exit 1; }
}
rebased trunk main
rebased two-moves main
rebased same-file main
rebased milestone milestone-2

LOCKED='exit 0 # the locked test'
# other_content <name>: the branch's first commit changes the lock commit's test files, with other content.
other_content() {
  ( fx_restore main
    fx_issue_branch 5
    t="$WORK/test/acceptance/5.test.sh"
    fx_write_test 5 "$LOCKED"
    case "$1" in
      with-code) echo "the code" > "$WORK/app.txt" ;;
      trailing-space) fx_write_test 5 "$LOCKED " ;;
      crlf) fx_write_test 5 "$LOCKED"$'\r' ;;
      no-newline) printf '#!/usr/bin/env bash\n%s' "$LOCKED" > "$t" ;;
      other-comment) fx_write_test 5 'exit 0 # a draft of the test' ;;
      nul) printf '#!/usr/bin/env bash\nexit 0 # \000b\n' > "$t" ;;
      extra-file) echo "notes" > "$WORK/test/acceptance/5-notes.txt" ;;
    esac
    fx_commit_here "Add acceptance tests for #5"
    first="$(git -C "$WORK" rev-parse HEAD)"
    g push -q -u origin "$BRANCH"
    if [ "$1" = nul ]; then
      g switch -q --detach origin/main
      mkdir -p "$WORK/test/acceptance"
      printf '#!/usr/bin/env bash\nexit 0 # \000a\n' > "$t"
      fx_commit_here "Add acceptance tests for #5"
      LOCK="$(git -C "$WORK" rev-parse HEAD)"
      g push -q origin HEAD:refs/tags/acceptance/5
    else
      lock_on_base main plain "$LOCKED"
    fi
    git -C "$WORK" diff --quiet "$first" "$LOCK" && fail "setup: the first commit has the lock's content"
    g switch -q "$BRANCH"
    # Make the tests the locked ones.
    g rm -q -r test
    g checkout "$LOCK" -- test
    [ -z "$(git -C "$WORK" status --porcelain)" ] || fx_commit_here "Fix the tests for #5"
    echo "more code" >> "$WORK/app.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9
    [ "$(first_commit main)" = "$first" ] || fail "setup: the first commit isn't $first"
    git -C "$WORK" diff --quiet "$LOCK" "$HEAD_SHA" -- test || fail "setup: the head's tests aren't the locked ones"
    [ -n "$(git -C "$WORK" diff --name-only "$first^" "$first" -- test/acceptance/5.test.sh)" ] \
      || fail "setup: the first commit doesn't change the locked test file"

    fx_gate 9 --dry-run
    expect_status 1
    expect_line "GATE: NOT READY"
    fx_gate 9
    expect_status 1
    expect_line "GATE: NOT READY"
    state_is '.pulls["9"].merged == false'
  ) || { echo "case: other content, $1" >&2; exit 1; }
}
for c in with-code trailing-space crlf no-newline other-comment nul extra-file; do other_content "$c"; done
exit 0
