#!/usr/bin/env bash
# #32: Given tests unlocked with --amend and not relocked, when lock-tests.sh --amend runs again, then it
# exits 1.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
fx_lock --amend "the test is wrong"
expect_status 0
fx_lock --amend "the test is still wrong"
expect_status 1
