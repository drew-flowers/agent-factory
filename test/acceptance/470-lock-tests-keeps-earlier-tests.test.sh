#!/usr/bin/env bash
# #470: Given a first lock's commit that modifies, deletes, renames, or changes the mode or the type of a file that
# is in ACCEPTANCE_DIR at the base, with or without new files, when lock-tests.sh runs, then it exits 1 before any
# push or comment. Its error names each such file, and says to keep that file as it is at the base.
# Edges: a file name with a space, a file name that starts with "-", a file in a folder under ACCEPTANCE_DIR, a
# change to the mode alone, a file that becomes a symbolic link, and a commit that adds no file. The cases are
# KEPT_CASES in 470-lib.sh.
# Each case runs on each way that lock-tests.sh reaches a first lock's commit:
# - staged: the change is in the clone, not committed, and lock-tests.sh would commit it.
# - committed: the change is the branch's only commit, "Add acceptance tests for #5", made by hand.
# - after code: that commit, then a code commit, with no tag yet, as after a run that warned that no tag came.
# "Says to keep that file as it is at the base": a line says to keep it as it is at main.
# "Before any push or comment": origin's copy of the branch doesn't change, and no comment appears on issue 5.
# The lock workflow is installed, so a lock that got through would get its tag. Each case starts from the saved
# fixture "earlier", made by earlier_tests in 470-lib.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/470-lib.sh"

# refused <way> <case>: from the fixture, make the case's change in the way, run lock-tests.sh, and expect it to
# refuse.
refused() {
  local before after
  fx_restore earlier
  case "$1" in
    staged) kept_change "$2" ;;
    committed) kept_commit "$2" ;;
    after-code) kept_commit "$2"; code_commit a ;;
  esac
  before="$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH" || true)"
  fx_lock
  expect_status 1
  expect_names "$(cat "$OUT")" "lock-tests.sh's output"
  grep -qiE 'keep.*as (it is|they are) at .*main' "$OUT" \
    || fail "the output doesn't say to keep the files as they are at main"
  after="$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH" || true)"
  [ "$after" = "$before" ] || fail "origin's $BRANCH moved from '$before' to '$after'"
  [ -z "$(fx_comments 5)" ] || fail "a comment appeared on issue 5: $(fx_comments 5)"
  [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "origin has a lock tag: $(git -C "$ORIGIN" tag -l)"
}

fx_repo main on
earlier_tests
fx_save earlier

for w in staged committed after-code; do
  for c in $KEPT_CASES; do
    ( refused "$w" "$c" ) || { echo "case: $w, $c" >&2; exit 1; }
  done
done
exit 0
