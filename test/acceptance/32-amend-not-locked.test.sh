#!/usr/bin/env bash
# #32: Given tests that aren't locked, when lock-tests.sh --amend "<reason>" runs, then it exits 1.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock --amend "the test is wrong"
expect_status 1
