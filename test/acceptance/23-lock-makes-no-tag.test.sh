#!/usr/bin/env bash
# #23: Given the same run, lock-tests.sh creates no tag, in the clone or on origin.
# The test also checks a relock after --amend, which makes the first amendment.
source "$(dirname "$0")/../lib/factory.sh"
no_tags() {
  [ -z "$(git -C "$WORK" tag -l)" ] || fail "$1: the clone has tags: $(git -C "$WORK" tag -l | tr '\n' ' ')"
  [ -z "$(git -C "$ORIGIN" tag -l)" ] || fail "$1: origin has tags: $(git -C "$ORIGIN" tag -l | tr '\n' ' ')"
}
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
no_tags "after locking"
fx_lock --amend "the test leaks a temporary folder"
expect_status 0
fx_write_test 5 'exit 0 # fixed'
fx_lock
expect_status 0
no_tags "after relocking"
