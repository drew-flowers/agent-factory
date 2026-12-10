#!/usr/bin/env bash
# #14: Given a REST-only gh and a ready PR, when the gate runs without --dry-run, then it squash-merges the PR
# and deletes the PR's branch. The merge request names the head commit that the gate checked.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 3 7
fx_gate 7
expect_status 0
state_is '.pulls["7"].merged == true'
state_is '.pulls["7"].merge_method == "squash"'
state_is ".pulls[\"7\"].merge_sha_requested == \"$HEAD_SHA\""
if git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH" >/dev/null; then fail "branch $BRANCH still exists"; fi
