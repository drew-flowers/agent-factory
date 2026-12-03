#!/usr/bin/env bash
# An --amend reason with Co-Authored-By: lines, in any case, still gives an amendment commit without them,
# and keeps the rest of the reason.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
fx_lock --amend "$(printf 'the test is wrong\n\nCo-Authored-By: Claude <noreply@anthropic.com>\nco-authored-by: Someone <a@b.c>')"
expect_status 0
fx_write_test 5 'exit 0 # fixed'
fx_lock
expect_status 0
sha="$(git -C "$ORIGIN" rev-parse -q --verify refs/heads/acceptance/5.1)" || fail "origin has no acceptance/5.1"
msg="$(git -C "$ORIGIN" log -1 --format=%B "$sha")"
grep -qiE '^Co-Authored-By:' <<<"$msg" && fail "the amendment commit names a co-author: $msg"
grep -qxF "the test is wrong" <<<"$msg" || fail "the amendment commit lost the reason: $msg"
exit 0
