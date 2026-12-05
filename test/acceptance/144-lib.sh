# shellcheck shell=bash
# For the #144 tests. Source it after test/lib/factory.sh and test/acceptance/123-lib.sh.
# "A hand-made lock commit" is the only commit on the issue branch after the base. It has the subject
# "Add acceptance tests for #5" and changes a file outside ACCEPTANCE_DIR. Nothing is staged, and issue 5 has no
# lock tag. The issue is 5, and its branch is issue-5-change.

# CODE_CASES: the cases of a hand-made lock commit, each a change that hand_change makes.
# shellcheck disable=SC2034
CODE_CASES="with-code only-code several deletes renames mode sibling-dir sibling-file other-dir milestone pushed
pushed-older"

# earlier_test <dir>: main already holds another issue's test in <dir>, as in a project that has used the
# factory. So ACCEPTANCE_DIR exists even when the lock commit adds no test.
earlier_test() {
  fx_on main
  mkdir -p "$WORK/$1"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/$1/1.test.sh"
  fx_commit main "Add acceptance tests for #1"
}

# dir_of_case <case>: ACCEPTANCE_DIR in the case.
dir_of_case() { if [ "$1" = other-dir ]; then echo spec/locked; else echo test/acceptance; fi; }

# setup_case <case>: a repo whose trunk is main, with an earlier test in test/acceptance. The case "other-dir"
# sets ACCEPTANCE_DIR to spec/locked, with an earlier test there too. The case "milestone" puts issue 5 in
# milestone 2, whose branch has a commit that main lacks. Starts the issue branch from the base, and sets BASE.
setup_case() {
  fx_repo main on
  earlier_test test/acceptance
  if [ "$1" = other-dir ]; then
    fx_set main ACCEPTANCE_DIR spec/locked
    earlier_test spec/locked
  fi
  BASE=main
  if [ "$1" = milestone ]; then
    fx_branch milestone-2
    base_moves milestone-2
    BASE=milestone-2
  fi
  fx_issue_branch 5 "$BASE"
  [ "$BASE" = main ] || in_milestone 2
}

# lock_commit: commit every change in the clone as "Add acceptance tests for #5".
lock_commit() { fx_commit_here "Add acceptance tests for #5"; }

# is_lock_commit: fail the test unless HEAD is the only commit on the branch after the base, with the subject
# "Add acceptance tests for #5", nothing is staged, and origin has no lock tag of issue 5. Sets SHA to HEAD.
is_lock_commit() {
  SHA="$(git -C "$WORK" rev-parse HEAD)"
  [ "$(git -C "$WORK" rev-list --count "$SHA" --not "origin/$BASE")" = 1 ] \
    || fail "setup: the lock commit isn't the only commit after $BASE"
  [ "$(git -C "$WORK" log -1 --format=%s)" = "Add acceptance tests for #5" ] || fail "setup: the subject"
  git -C "$WORK" diff --cached --quiet || fail "setup: something is staged"
  [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/5*')" ] || fail "setup: issue 5 has a lock tag"
}

# hand_change <case>: after setup_case <case>, make the hand-made lock commit of the case. Sets SHA, and OUTSIDE
# to the files outside ACCEPTANCE_DIR that it changes, one a line. Each case but only-code also adds issue 5's
# test. In "pushed", the branch is on origin already. In "pushed-older", origin holds an earlier lock commit of
# the branch with only the test, and the clone's commit replaces it, as a hand-made amend of a commit does.
hand_change() {
  fx_write_test 5 'exit 0 # the hand-made lock'
  case "$1" in
    with-code | milestone | pushed) echo code > "$WORK/code.txt"; OUTSIDE="code.txt" ;;
    only-code) rm -f "$WORK/test/acceptance/5.test.sh"; echo code > "$WORK/code.txt"; OUTSIDE="code.txt" ;;
    several)
      mkdir -p "$WORK/src"
      echo a > "$WORK/src/a b.txt"; echo b > "$WORK/say \"hi\".txt"; echo c > "$WORK/-dash.txt"
      echo d > "$WORK/star*.txt"
      OUTSIDE="src/a b.txt
say \"hi\".txt
-dash.txt
star*.txt" ;;
    deletes) g rm -q README.md; OUTSIDE=README.md ;;
    renames) g mv README.md test/acceptance/README.md; OUTSIDE=README.md ;;
    mode) chmod +x "$WORK/README.md"; OUTSIDE=README.md ;;
    sibling-dir)
      mkdir -p "$WORK/test/acceptance-more"; echo 'exit 0' > "$WORK/test/acceptance-more/5.test.sh"
      OUTSIDE=test/acceptance-more/5.test.sh ;;
    sibling-file) echo notes > "$WORK/test/acceptance.txt"; OUTSIDE=test/acceptance.txt ;;
    other-dir)
      printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/spec/locked/5.test.sh"
      OUTSIDE=test/acceptance/5.test.sh ;;
    pushed-older)
      lock_commit; g push -q origin "$BRANCH"
      echo code > "$WORK/code.txt"; g add -A; g commit -q --amend --no-edit
      OUTSIDE="code.txt" ;;
    *) fail "setup: no case $1" ;;
  esac
  [ "$1" = pushed-older ] || lock_commit
  [ "$1" != pushed ] || g push -q origin "$BRANCH"
  is_lock_commit
  [ -n "$(git -C "$WORK" diff --name-only "$SHA^" "$SHA" -- . ":(exclude,literal)$(dir_of_case "$1")")" ] \
    || fail "setup: the lock commit changes no file outside ACCEPTANCE_DIR"
}

# lock_comments: print the bodies of issue 5's comments whose first line starts "factory-lock:", one JSON string
# a line.
lock_comments() {
  jq -c '(.comments["5"] // [])[] | .body | select(split("\n")[0] | startswith("factory-lock:"))' "$FAKE_GH_STATE"
}
