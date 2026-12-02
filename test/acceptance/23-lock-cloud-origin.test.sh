#!/usr/bin/env bash
# #23: Given an origin that rejects every push that contains a tag, as a cloud session's proxy does, when
# lock-tests.sh locks or relocks tests, then it exits 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_reject_tags
# The fixture works: origin refuses a tag.
git -C "$WORK" tag probe || fail "git tag"
git -C "$WORK" push -q origin refs/tags/probe 2>/dev/null && fail "origin accepted a tag push"
git -C "$WORK" tag -d probe >/dev/null
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
fx_lock --amend "the test leaks a temporary folder"
expect_status 0
fx_write_test 5 'exit 0 # fixed'
fx_lock
expect_status 0
