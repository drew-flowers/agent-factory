#!/usr/bin/env bash
# A rerun of lock-tests.sh picks up where a run stopped after committing the tests:
# - The comment failed, on a first lock or a relock: the rerun posts it and locks. A relock keeps the tests
#   unlocked until the comment is posted.
# - The comment was posted but no tag came: the rerun waits again and posts no second comment.
# - HEAD has its tag: the rerun says there are no changes, as before.
# A FACTORY_LOCK_WAIT with a leading zero, such as 08, is a number of seconds, not an error.
source "$(dirname "$0")/../lib/factory.sh"
lock_comments() { fx_comments 5 | jq -r 'split("\n")[0]' | grep -c '^factory-lock: ' || true; }
# no_comment: GitHub refuses a new comment on issue 5, and still answers every other call.
no_comment() { export FAKE_GH_FAIL='^POST .*/issues/5/comments$'; }

# The first lock's comment fails.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  no_comment
  fx_lock
  expect_status 1
  expect_output "run lock-tests.sh again"
  unset FAKE_GH_FAIL
  fx_lock
  expect_status 0
  expect_line "locked: acceptance/5"
  [ "$(lock_comments)" = 1 ] || fail "expected one lock comment: $(fx_comments 5)"
) || { echo "in a first lock whose comment failed" >&2; exit 1; }

# The relock's comment fails.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_lock
  expect_status 0
  fx_lock --amend "the test is wrong"
  expect_status 0
  fx_write_test 5 'exit 0 # fixed'
  no_comment
  fx_lock
  expect_status 1
  [ -e "$(git -C "$WORK" rev-parse --path-format=absolute --git-path factory-amend-5)" ] \
    || fail "a relock whose comment failed locked the tests again"
  unset FAKE_GH_FAIL
  fx_lock
  expect_status 0
  expect_line "locked: acceptance/5.1"
  [ ! -e "$(git -C "$WORK" rev-parse --path-format=absolute --git-path factory-amend-5)" ] \
    || fail "the relock left the tests unlocked"
  fx_comments 5 | jq -r . | grep -qxF "the test is wrong" || fail "the relock's comment lacks the reason"
) || { echo "in a relock whose comment failed" >&2; exit 1; }

# No tag came, then a rerun, then the tag.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  export FAKE_GH_ACTIONS=""
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  FACTORY_LOCK_WAIT=0 fx_lock
  expect_status 0
  FACTORY_LOCK_WAIT=0 fx_lock
  expect_status 0
  grep -i warn "$OUT" | grep -qF acceptance/5 || fail "the rerun didn't warn about acceptance/5"
  [ "$(lock_comments)" = 1 ] || fail "the rerun asked again: $(fx_comments 5)"
  git -C "$ORIGIN" tag acceptance/5 "$(git -C "$WORK" rev-parse HEAD)" || fail "setup: tag"
  fx_lock
  expect_status 1
  expect_output "no changes"
) || { echo "in a rerun after no tag came" >&2; exit 1; }

# A leading zero.
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  FACTORY_LOCK_WAIT=08 fx_lock
  expect_status 0
  expect_line "locked: acceptance/5"
) || { echo "with FACTORY_LOCK_WAIT=08" >&2; exit 1; }
exit 0
