#!/usr/bin/env bash
# #139: Given a branch whose first commit changes the lock commit's test files, but with other content, when the
# gate runs on the PR, then it refuses.
# The lock commit is on the base and changes only tests. A later branch commit makes the tests the locked ones, so
# nothing else is wrong with the PR. The first commit's other content: the tests with code beside them, a line
# with a trailing space, a line ending in CRLF, no newline at the end, another comment, a NUL byte followed by
# other bytes than the lock's, and an extra file beside the tests. The gate doesn't merge the PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/139-lib.sh"
LOCKED='exit 0 # the locked test'
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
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
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in with-code trailing-space crlf no-newline other-comment nul extra-file; do run_case "$c"; done
exit 0
