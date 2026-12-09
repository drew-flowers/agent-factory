#!/usr/bin/env bash
# #57: Given the tag acceptance/5 exists, when the same comment arrives, then the script creates acceptance/5.1.
# Given acceptance/5.1 exists too, it creates acceptance/5.2. It never moves or deletes an existing tag.
# Each lock is at a new commit, so a moved tag would show. Tags of other issues, acceptance/50 and acceptance/5x,
# don't count as issue 5's.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue 5
fx_permission builder write
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g push -q origin "$BRANCH"
first="$(git -C "$WORK" rev-parse HEAD)"
git -C "$WORK" tag acceptance/5 "$first" && git -C "$WORK" push -q origin refs/tags/acceptance/5 || fail "setup: tag"
git -C "$WORK" tag acceptance/50 "$first" && git -C "$WORK" push -q origin refs/tags/acceptance/50 || fail "setup: tag"
git -C "$WORK" tag acceptance/5x "$first" && git -C "$WORK" push -q origin refs/tags/acceptance/5x || fail "setup: tag"

shas=()
for k in 1 2; do
  fx_write_test 5 "exit 0 # fix $k"
  fx_commit_here "Amend acceptance tests for #5"
  g push -q origin "$BRANCH"
  shas[k]="$(git -C "$WORK" rev-parse HEAD)"
  fx_lock_event created 5 builder "$(printf 'factory-lock: %s\n\nthe test was wrong (%s)' "${shas[k]}" "$k")"
  fx_lock_workflow
  expect_status 0
  [ "$(fx_tag "acceptance/5.$k")" = "${shas[k]}" ] || fail "no tag acceptance/5.$k at ${shas[k]}"
done
[ "$(fx_tag acceptance/5)" = "$first" ] || fail "acceptance/5 moved"
[ "$(fx_tag acceptance/5.1)" = "${shas[1]}" ] || fail "acceptance/5.1 moved"
[ "$(fx_tag acceptance/50)" = "$first" ] || fail "acceptance/50 moved"
[ "$(fx_tag acceptance/5x)" = "$first" ] || fail "acceptance/5x moved"
[ -z "$(fx_tag acceptance/5.3)" ] || fail "an extra tag acceptance/5.3"
exit 0
