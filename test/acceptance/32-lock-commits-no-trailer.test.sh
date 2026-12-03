#!/usr/bin/env bash
# #32: Given any commit that lock-tests.sh makes, its message has no line that starts with Co-Authored-By:.
# The commits: the first lock, acceptance/5, and an amendment, acceptance/5.1.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
fx_lock --amend "the test is wrong"
expect_status 0
fx_write_test 5 'exit 0 # fixed'
fx_lock
expect_status 0
for lock in acceptance/5 acceptance/5.1; do
  sha="$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$lock")" || fail "origin has no $lock"
  git -C "$ORIGIN" log -1 --format=%B "$sha" | grep -qiE '^Co-Authored-By:' \
    && fail "the commit of $lock names a co-author: $(git -C "$ORIGIN" log -1 --format=%B "$sha")"
done
exit 0
