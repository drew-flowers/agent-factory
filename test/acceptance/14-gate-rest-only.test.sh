#!/usr/bin/env bash
# #14, #20, #153: Given a REST-only gh and a ready PR into main, with AUTO_MERGE on:
# - when the gate runs without --dry-run, then it squash-merges the PR and deletes the PR's branch. The merge
#   request names the head commit that the gate checked.
# - when the PR has more than 30 comments, and the verdict is the last one, then the gate reads every comment.
# - when the issue has more than 30 labels, and risk:low is the last one, then the gate finds each label.
# - when the issue has no factory:review label, then the gate merges it and exits 0 (#153).
# - when the caller set neither MSYS_NO_PATHCONV nor MSYS2_ARG_CONV_EXCL, then each gh and git call the gate makes
#   still gets its arguments unchanged (#20). The gate's whole path to a merge runs: fetching refspecs with ":",
#   reading ref:path from the trunk, a worktree for the check, and the REST calls. A changed argument fails one of
#   these steps. Every other test of the gate that passes in Git Bash on Windows is the rest of this criterion.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 3 7
fx_save ready

fx_gate 7
expect_status 0
state_is '.pulls["7"].merged == true'
state_is '.pulls["7"].merge_method == "squash"'
state_is ".pulls[\"7\"].merge_sha_requested == \"$HEAD_SHA\""
if git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH" >/dev/null; then fail "branch $BRANCH still exists"; fi

fx_restore ready
fx_state '.comments["7"] = ([range(1; 130)] | map({id: ., body: "comment \(.)"})) + .comments["7"]'
fx_gate 7 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into main"

fx_restore ready
fx_state '.issues["3"].labels = ([range(1; 35)] | map({name: "label-\(.)"})) + [{name: "risk:low"}]'
fx_gate 7 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into main"

fx_restore ready
fx_state '.issues["3"].labels = [{name: "risk:low"}]'
fx_gate 7
expect_status 0
expect_line "GATE: MERGED into main"
state_is '.pulls["7"].merged == true'

fx_restore ready
unset MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL
: > "$FAKE_GH_LOG"
fx_gate 7
expect_status 0
expect_line "check: pass"
expect_line "GATE: MERGED into main"
state_is '.pulls["7"].merged == true'
state_is ".pulls[\"7\"].merge_sha_requested == \"$HEAD_SHA\""
bad="$(jq -r 'select(.path | startswith("repos/{owner}/{repo}/") | not) | .path' "$FAKE_GH_LOG")"
[ -z "$bad" ] || fail "gh got changed paths: $bad"
jq -e 'select(.method == "PUT" and .path == "repos/{owner}/{repo}/pulls/7/merge")' "$FAKE_GH_LOG" >/dev/null \
  || fail "no merge call with the path unchanged"
