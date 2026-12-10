#!/usr/bin/env bash
# #14, #153: Given a REST-only gh, the trunk main with AUTO_MERGE off, and a ready PR into milestone-5 for an issue
# of milestone 5:
# - when the gate merges a PR with flags, then it adds factory:flagged, posts the factory-flags: comment, and closes
#   the issue (#14).
# - when the PR merged already, by something other than this run of the gate, and its base gained a commit since,
#   then the gate removes factory:review and closes the issue. It prints "GATE: ALREADY MERGED" and exits 0. A
#   risk:high issue with no factory:flagged label gets it, and the PR has one factory-flags: comment, also after
#   the gate runs on it twice (#153).
# - when the call that closes the issue fails, then the gate exits 1. Its output names that call and doesn't contain
#   "GATE: MERGED". When the call that adds factory:flagged fails, then the gate exits 1 and its output names that
#   call (#153).
# - when the issue has no factory:review label, then the gate merges it with a flag and exits 0 (#153).
# Given a ready PR into main for an issue in no milestone, when the gate needs the owner, then it adds the
# factory:needs-human label to the issue and posts its comment on the PR (#14).
source "$(dirname "$0")/153-lib.sh"
fx_repo main off
fx_branch milestone-5
fx_save off
fx_pr 3 8 milestone-5
fx_state '.issues["3"].milestone = {number: 5, title: "Five"}'
fx_save milestone

# labels <labels JSON>: the PR into milestone-5, with these labels on its issue.
labels() {
  fx_restore milestone
  fx_state --argjson l "$1" '.issues["3"].labels = $l'
}
LOW='[{"name": "risk:low"}, {"name": "factory:review"}]'
HIGH='[{"name": "risk:high"}, {"name": "factory:review"}]'

labels "$HIGH"
fx_gate 8
expect_status 0
state_is '.pulls["8"].merged == true'
state_is '.issues["3"].labels | map(.name) | index("factory:flagged")'
state_is '.comments["8"] | map(select(.body | startswith("factory-flags:"))) | length == 1'
state_is '.issues["3"].state == "closed"'

labels "$LOW"
fx_merged 8
fx_gate 8
expect_status 0
expect_line "GATE: ALREADY MERGED"
state_is '.issues["3"].labels | map(.name) | index("factory:review") | not'
state_is '.issues["3"].state == "closed"'
expect_not_merged_line

labels "$HIGH"
fx_merged 8
fx_gate 8
expect_status 0
expect_line "GATE: ALREADY MERGED"
state_is '.issues["3"].labels | map(.name) | index("factory:flagged")'
[ "$(flag_comments 8)" = 1 ] || fail "expected one factory-flags: comment, got $(flag_comments 8)"

labels "$HIGH"
fx_merged 8
fx_gate 8
expect_status 0
fx_gate 8
expect_status 0
expect_line "GATE: ALREADY MERGED"
state_is '.issues["3"].labels | map(.name) | index("factory:flagged")'
[ "$(flag_comments 8)" = 1 ] || fail "expected one factory-flags: comment after two runs, got $(flag_comments 8)"

labels "$LOW"
FAKE_GH_FAIL='^PATCH .*/issues/3$' fx_gate 8
expect_status 1
state_is '.pulls["8"].merged == true'
state_is '.issues["3"].state == "open"'
expect_names 'clos' '#3'
expect_not_merged_line

labels "$HIGH"
FAKE_GH_FAIL='^POST .*/issues/3/labels$' fx_gate 8
expect_status 1
state_is '.pulls["8"].merged == true'
state_is '.issues["3"].labels | map(.name) | index("factory:flagged") | not'
expect_names 'factory:flagged' '#3'

labels '[{"name": "risk:high"}]'
fx_gate 8
expect_status 0
expect_line "GATE: MERGED into milestone-5"
state_is '.pulls["8"].merged == true'
state_is '.issues["3"].state == "closed"'
state_is '.issues["3"].labels | map(.name) | index("factory:flagged")'

fx_restore off
fx_pr 3 7
fx_gate 7
expect_status 2
state_is '.issues["3"].labels | map(.name) | index("factory:needs-human")'
state_is '.comments["7"] | map(select(.body | startswith("factory-verdict:") | not)) | length == 1'
state_is '.comments["7"][-1].body | contains("AUTO_MERGE is off")'
state_is '.pulls["7"].merged == false'
