# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh, and the tests read TEMPLATE.
# For the #215 tests. Source it after test/lib/factory.sh.
# "That command" is skills/verify-pr/tools/print-rubric.sh <base>, run in a clone. "The base branch's REVIEW.md" is
# the file REVIEW.md at the root of the branch <base> on origin, which plays GitHub's copy.

REVIEW_SH="$ROOT/skills/verify-pr/tools/print-rubric.sh"
TEMPLATE="$ROOT/skills/shape/templates/REVIEW.md"

# review_bytes <file> <words>: write a REVIEW.md to <file> that holds <words>, with bytes that a careless reader
# changes: a byte that isn't valid UTF-8, a CRLF line end, a tab, leading spaces, and no newline at the end.
review_bytes() {
  printf '# Review\r\n\n  - %s\t\377 rule\n\nlast line, no newline' "$2" > "$1"
}

# review_pr <base>: a repo whose branch <base> on origin holds a REVIEW.md with the words "base rule", and a PR
# branch issue-5-change from <base> whose head changes REVIEW.md to hold "head rule". The clone is checked out at
# the PR's head, as the verifier's step 2 leaves it, and its working tree's REVIEW.md holds "local rule".
# $FX/base-review is the base's file.
review_pr() {
  fx_repo main
  [ "$1" = main ] || fx_branch "$1" main
  fx_on "$1"
  review_bytes "$WORK/REVIEW.md" "base rule"
  fx_commit "$1" "Add REVIEW.md on $1"
  cp "$WORK/REVIEW.md" "$FX/base-review"
  fx_issue_branch 5 "$1"
  review_bytes "$WORK/REVIEW.md" "head rule"
  fx_commit_here "Drop the base rule"
  g push -q origin "HEAD:refs/heads/$BRANCH" "HEAD:refs/pull/9/head"
  g switch -q --detach "$BRANCH"
  review_bytes "$WORK/REVIEW.md" "local rule"
}

# run_review <dir> <base>: run that command in <dir>. Sets STATUS. Standard output goes to $OUT.stdout, standard
# error to $OUT.stderr, and both to $OUT.
run_review() {
  STATUS=0
  (cd "$1" && bash "$REVIEW_SH" "$2") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_base_review: that command exited 0 and printed exactly the bytes of $FX/base-review.
expect_base_review() {
  expect_status 0
  cmp -s "$OUT.stdout" "$FX/base-review" || fail "it didn't print the base's REVIEW.md, byte for byte. It printed:
$(od -c "$OUT.stdout" | head -n 20)"
}
