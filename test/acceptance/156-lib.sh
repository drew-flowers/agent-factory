# shellcheck shell=bash
# For the #156 tests. Source it after test/lib/factory.sh, test/acceptance/123-lib.sh and 144-lib.sh.
# "The lock commit" is the first commit on the issue branch after the base. It has the subject
# "Add acceptance tests for #5" and changes only files in ACCEPTANCE_DIR. In each case the branch is on origin, at
# the clone's head, and nothing is staged. The issue is 5, and its branch is issue-5-change. The lock workflow
# gives no answer to a factory-lock: comment, as when the issue got stuck.

# AFTER_CODE_CASES: the cases of a branch with the lock commit and then code, each one that after_code makes.
# shellcheck disable=SC2034
AFTER_CODE_CASES="one two milestone other-dir base-moved asked refused-earlier code-in-tests-dir"

# after_code <case>: a repo set up as setup_case <case> does in 144-lib.sh, then the lock commit, then code. Sets
# LOCK to the lock commit, and HEAD_SHA to the branch's head. The cases:
#   one                one code commit after the lock commit.
#   two                two code commits.
#   milestone          issue 5 is in milestone 2, whose branch has a commit that main lacks.
#   other-dir          ACCEPTANCE_DIR is spec/locked.
#   base-moved         the base gets a new commit after the branch starts.
#   asked              an earlier run already posted "factory-lock: <the lock commit>", which got no answer.
#   refused-earlier    a refusal of an earlier commit is already on the issue.
#   code-in-tests-dir  a code commit also changes the test in ACCEPTANCE_DIR.
after_code() {
  local dir
  setup_case "$1"
  export FAKE_GH_ACTIONS=""
  dir="$(dir_of_case "$1")"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/$dir/5.test.sh"
  lock_commit
  is_lock_commit
  LOCK="$SHA"
  echo "code a" > "$WORK/a.txt"; fx_commit_here "Code: a"
  case "$1" in
    two) echo "code b" > "$WORK/b.txt"; fx_commit_here "Code: b" ;;
    code-in-tests-dir)
      echo "# more" >> "$WORK/$dir/5.test.sh"; echo "code c" > "$WORK/c.txt"; fx_commit_here "Code: c" ;;
    base-moved) base_moves main ;;
  esac
  g push -q origin "$BRANCH"
  HEAD_SHA="$(git -C "$WORK" rev-parse HEAD)"
  case "$1" in
    asked) printf 'factory-lock: %s\n' "$LOCK" | gh api repos/o/r/issues/5/comments -F body=@- >/dev/null \
             || fail "setup: can't post the earlier comment" ;;
    refused-earlier) printf 'factory-lock refused: an earlier commit\n' \
             | gh api repos/o/r/issues/5/comments -F body=@- >/dev/null || fail "setup: can't post the refusal" ;;
  esac
  git -C "$WORK" diff --cached --quiet || fail "setup: something is staged"
  [ "$(git -C "$ORIGIN" rev-parse "refs/heads/$BRANCH")" = "$HEAD_SHA" ] || fail "setup: the branch isn't on origin"
  [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/5*')" ] || fail "setup: issue 5 has a lock tag"
}

# lock_asks <sha>: print the number of issue 5's comments whose first line is "factory-lock: <sha>".
lock_asks() {
  jq --arg l "factory-lock: $1" '[(.comments["5"] // [])[] | .body | split("\n")[0] | rtrimstr("\r")
                                  | select(. == $l)] | length' "$FAKE_GH_STATE"
}
