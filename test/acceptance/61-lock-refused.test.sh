#!/usr/bin/env bash
# #61: Given a reply on issue 5 that starts with "factory-lock refused:" and comes after lock-tests.sh's comment,
# then it exits 1 and prints the reply.
# The reply is the lock workflow's own, because the builder has no write access. A refusal from before the
# comment doesn't count: with it there and a workflow that tags the commit, lock-tests.sh exits 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_permission builder read
FACTORY_LOCK_WAIT=30 fx_lock
expect_status 1
reply="$(fx_comments 5 | jq -r . | grep '^factory-lock refused:' | head -n 1)"
[ -n "$reply" ] || fail "setup: the workflow posted no refusal. Comments: $(fx_comments 5)"
expect_output "$reply"

# An old refusal, then a lock that works.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_state '.comments["5"] = [{id: 1, body: "factory-lock refused: an old refusal", user: {login: "github-actions[bot]"}}]'
  fx_write_test 5 'exit 0'
  FACTORY_LOCK_WAIT=30 fx_lock
  expect_status 0
  expect_line "locked: acceptance/5"
) || { echo "with an old refusal before the comment" >&2; exit 1; }
exit 0
