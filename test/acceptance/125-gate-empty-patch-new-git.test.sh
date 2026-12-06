#!/usr/bin/env bash
# #125: Given git 2.39 or later and a PR whose head has the base's tree, when the gate runs, then its output
# doesn't contain the message about git 2.39. The PR has a verdict for an earlier head, so the gate looks for a
# verdict to carry over, and refuses for want of one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/125-lib.sh"
git patch-id --verbatim < /dev/null > /dev/null 2>&1 || fail "setup: this git has no patch-id --verbatim (before 2.39)"
fx_repo main on
empty_patch_pr

fx_gate 9 --dry-run
expect_status 1
expect_output "- no verdict for $HEAD_SHA: run verify-pr"
! grep -qE "$MESSAGE_239" "$OUT" || fail "with --dry-run, the output has the message about git 2.39"

fx_gate 9
expect_status 1
expect_output "- no verdict for $HEAD_SHA: run verify-pr"
! grep -qE "$MESSAGE_239" "$OUT" || fail "the output has the message about git 2.39"
exit 0
