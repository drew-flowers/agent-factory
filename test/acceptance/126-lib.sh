# shellcheck shell=bash
# For the #126 tests. Source it after test/lib/factory.sh.
# "A tag at a blob" is a lock tag on origin that names a file's contents, not a commit. "The PR" is PR 9 of issue 5.
# Each PR is otherwise ready, and AUTO_MERGE is on, so a gate that took the tag for a lock would merge the PR.

# pr_with_first_lock <test body at the head>: a repo with AUTO_MERGE on, and branch issue-5-change with the first
# lock acceptance/5 on origin, at a commit whose test is 'exit 0 # locked'. The head sets the test to <test body>
# and adds the code. The branch isn't pushed yet: open the PR with fx_pr_open 5 9.
pr_with_first_lock() {
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0 # locked'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  fx_write_test 5 "$1"
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
}

# origin_blob <text>: write a file with <text> into origin's objects, and print its blob's id.
origin_blob() {
  printf '%s\n' "$1" | git -C "$ORIGIN" hash-object -w --stdin || fail "hash-object"
}

# tag_on_origin plain|annotated <name> <object>: make tag <name> on origin at <object>, which may be any object.
# A plain tag is a ref straight to the object. An annotated tag is a tag object that points to it.
tag_on_origin() {
  if [ "$1" = plain ]; then
    git -C "$ORIGIN" update-ref "refs/tags/$2" "$3" || fail "setup: update-ref $2"
  else
    git -C "$ORIGIN" tag -a "$2" -m "$2" "$3" || fail "setup: tag -a $2"
  fi
  [ "$(git -C "$ORIGIN" rev-parse "refs/tags/$2^{}")" = "$3" ] || fail "setup: origin's $2 doesn't lead to $3"
}

# expect_not_a_commit <name>: a refusal line of the gate names lock tag <name> and says that it isn't a commit.
expect_not_a_commit() {
  local name="${1//./\\.}"
  grep -E "^- .*$name([^.0-9]|\$)" "$OUT" | grep -qE "(isn't|is not|isn’t) a commit" \
    || fail "no refusal line that names $1 and says that it isn't a commit"
}

# refuses_for_real: run for real, the gate exits 1 with NOT READY, and the PR doesn't merge.
refuses_for_real() {
  fx_gate 9
  expect_status 1
  expect_line "GATE: NOT READY"
  state_is '.pulls["9"].merged == false'
}
