#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given a results file with a `fail rule:<name>` line, when lock-tests.sh runs to lock new tests, then it
# refuses, as for any failed step: it exits 1, prints the line, and makes no commit, posts no comment and pushes
# nothing. The new test fails, as a new test does before its work is done.
source "$(dirname "$0")/../lib/factory.sh"
# comment_posts: how many comments the run posted on any issue, from the fake GitHub's log.
comment_posts() { jq -s '[.[] | select(.method == "POST" and (.path | test("/comments$")))] | length' "$FAKE_GH_LOG"; }
fx_repo main on
# The check reports every test by running it, and a rule that failed.
# shellcheck disable=SC2016 # The check's text, expanded when it runs.
fx_check_script main 'r="${FACTORY_RESULTS:-}"
cd "$1" || exit 1
[ -z "$r" ] || : > "$r"
[ -z "$r" ] || echo "fail rule:a.sh" >> "$r"
while IFS= read -r t; do
  if bash "$t" > /dev/null 2>&1; then x=pass; else x=fail; fi
  [ -z "$r" ] || echo "$x $t" >> "$r"
done < <(find test -type f -name "*.test.sh" 2>/dev/null | sort)
exit 1'
fx_issue_branch 5
before="$(git -C "$WORK" rev-parse HEAD)"
posts="$(comment_posts)"
fx_write_test 5 'exit 1'
fx_lock
expect_status 1
expect_output "fail rule:a.sh"
[ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "lock-tests.sh made a commit"
[ "$(comment_posts)" = "$posts" ] || fail "lock-tests.sh posted a comment"
[ -z "$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH")" ] || fail "lock-tests.sh pushed $BRANCH"
exit 0
