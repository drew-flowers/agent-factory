#!/usr/bin/env bash
# An --amend reason reaches the amendment commit even when it has a byte that isn't valid UTF-8, in a UTF-8
# locale. A reason with nothing but Co-Authored-By: lines is refused: it would leave the commit with no reason.
source "$(dirname "$0")/../lib/factory.sh"
export LC_ALL=C.UTF-8
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0

fx_lock --amend "$(printf 'Co-Authored-By: Claude <noreply@anthropic.com>\n  \n')"
expect_status 1
expect_output "reason is empty"
[ -e "$(git -C "$WORK" rev-parse --path-format=absolute --git-path factory-amend-5)" ] \
  && fail "a refused --amend unlocked the tests"

fx_lock --amend "$(printf 'the test is wrong \xff here\nCo-Authored-By: Claude <noreply@anthropic.com>')"
expect_status 0
fx_write_test 5 'exit 0 # fixed'
fx_lock
expect_status 0
sha="$(git -C "$ORIGIN" rev-parse -q --verify refs/heads/acceptance/5.1)" || fail "origin has no acceptance/5.1"
# git log may show the byte re-encoded, so match the text on either side of it.
msg="$(git -C "$ORIGIN" log -1 --format=%B "$sha")"
grep -aqE '^the test is wrong .+ here$' <<<"$msg" || fail "the amendment commit lost the reason: $msg"
grep -qiE '^Co-Authored-By:' <<<"$msg" && fail "the amendment commit names a co-author: $msg"
exit 0
