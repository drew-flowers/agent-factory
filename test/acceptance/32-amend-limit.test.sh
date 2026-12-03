#!/usr/bin/env bash
# #32: Given two amendments, when lock-tests.sh --amend runs, then it exits 1 and tells the builder to escalate.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # first lock'
fx_lock
expect_status 0
for k in 1 2; do
  fx_lock --amend "amendment $k"
  expect_status 0
  fx_write_test 5 "exit 0 # amendment $k"
  fx_lock
  expect_status 0
done
git -C "$ORIGIN" rev-parse -q --verify refs/heads/acceptance/5.2 >/dev/null || fail "origin has no acceptance/5.2"
fx_lock --amend "amendment 3"
expect_status 1
grep -qi escalate "$OUT" || fail "lock-tests.sh doesn't tell the builder to escalate"
