#!/usr/bin/env bash
# #123: Given a `factory-lock:` comment for an amendment, with code commits before it, when the script runs, then
# it makes the tag.
# The first lock is on the base. Each of the two amendments comes after a new code commit. Only an amendment gets
# the tag there: with the issue's tags gone from origin, the last commit is a first lock, and the script refuses it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
fx_repo main on
fx_issue_branch 5
tests_commit
ask_lock
expect_locked acceptance/5
first="$SHA"
for k in 1 2; do
  code_commit "code-$k"
  tests_commit "amendment $k" Amend
  ask_lock
  expect_locked "acceptance/5.$k"
done
[ "$(fx_tag acceptance/5)" = "$first" ] || fail "acceptance/5 moved"
for t in acceptance/5 acceptance/5.1 acceptance/5.2; do git -C "$ORIGIN" tag -d "$t" >/dev/null || fail "setup: $t"; done
ask_lock
expect_refused
exit 0
