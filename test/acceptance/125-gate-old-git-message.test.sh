#!/usr/bin/env bash
# #125: Given a git whose patch-id refuses --verbatim, and a verdict for an earlier head, when the gate runs, then
# its output contains the message about git 2.39. Both for a head that changes a file, and for a head that has the
# base's tree.
source "$(dirname "$0")/../lib/factory.sh"
( source "$(dirname "$0")/../lib/factory.sh"; source "$(dirname "$0")/125-lib.sh"
  fx_repo main on
  fx_pr 5 9
  old="$HEAD_SHA"
  fx_pr_change 5 9 change-5.txt "a later change for #5"
  fx_verdicts 9 "factory-verdict: pass $old acceptance/5"
  old_git
  fx_gate 9 --dry-run
  expect_status 1
  expect_output "- no verdict for $HEAD_SHA: run verify-pr"
  grep -qE "$MESSAGE_239" "$OUT" || fail "a head that changes a file: the output has no message about git 2.39" ) || exit 1
( source "$(dirname "$0")/../lib/factory.sh"; source "$(dirname "$0")/125-lib.sh"
  fx_repo main on
  empty_patch_pr
  old_git
  fx_gate 9 --dry-run
  expect_status 1
  expect_output "- no verdict for $HEAD_SHA: run verify-pr"
  grep -qE "$MESSAGE_239" "$OUT" || fail "a head with the base's tree: the output has no message about git 2.39" ) || exit 1
exit 0
