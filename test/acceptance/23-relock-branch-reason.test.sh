#!/usr/bin/env bash
# #23: Given tests unlocked with --amend "<reason>" and then fixed, when lock-tests.sh relocks them, then origin
# has a branch acceptance/<N>.1. The message of its commit contains <reason>.
source "$(dirname "$0")/../lib/factory.sh"
reason="the setup leaks a temporary folder; it needs a trap"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
fx_lock --amend "$reason"
expect_status 0
fx_write_test 5 'exit 0 # fixed'
fx_lock
expect_status 0
amend="$(git -C "$ORIGIN" rev-parse -q --verify refs/heads/acceptance/5.1)" || fail "origin has no branch acceptance/5.1"
git -C "$ORIGIN" log -1 --format=%B "$amend" | grep -qF -- "$reason" || fail "the commit of acceptance/5.1 doesn't contain the reason:
$(git -C "$ORIGIN" log -1 --format=%B "$amend")"
