#!/usr/bin/env bash
# #20: Given the caller set neither variable, when the gate runs, then each gh and git call the gate makes
# still gets its arguments unchanged. (Every existing test of the gate passing in Git Bash on Windows is the
# rest of this criterion: the check runs them all.)
# This test runs the gate's whole path to a merge: fetching refspecs with ":", reading ref:path from the trunk,
# a worktree for the check, and the REST calls. A changed argument fails one of these steps.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 3 7 main
unset MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL
: > "$FAKE_GH_LOG"
fx_gate 7
expect_status 0
expect_line "check: pass"
expect_line "GATE: MERGED into main"
state_is '.pulls["7"].merged == true'
state_is ".pulls[\"7\"].merge_sha_requested == \"$HEAD_SHA\""
# Every REST call names the repo as gh's {owner}/{repo} placeholders, as the gate wrote it.
bad="$(jq -r 'select(.path | startswith("repos/{owner}/{repo}/") | not) | .path' "$FAKE_GH_LOG")"
[ -z "$bad" ] || fail "gh got changed paths: $bad"
jq -e 'select(.method == "PUT" and .path == "repos/{owner}/{repo}/pulls/7/merge")' "$FAKE_GH_LOG" >/dev/null \
  || fail "no merge call with the path unchanged"
