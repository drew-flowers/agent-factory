#!/usr/bin/env bash
# #15: Given the develop repo: master is the default branch and sets BASE_BRANCH=develop.
# - When the gate runs without --dry-run on a ready PR into develop, then it merges the PR and closes issue #N.
# - When master sets BASE_BRANCH=release and there's no release branch, and the gate runs without --dry-run on a
#   ready PR into develop, then it exits 1. Its output names release, and it makes no write to GitHub.
# - When the gate runs on a ready PR into master, then it exits 1. Its output has a line that contains
#   "belongs on develop".
# - When the config on develop also sets BASE_BRANCH=release, and the gate runs on a ready PR into develop, then it
#   exits 0.
# - When issue #N is risk:high in milestone 7, and the gate runs on a ready PR into milestone-7, then it exits 0.
#   The milestone-7 branch starts from develop. After the line "flags for the milestone review:", its output has a
#   line that contains risk:high.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_save repo
fx_pr 3 7 develop
fx_save develop

fx_gate 7
expect_status 0
state_is '.pulls["7"].merged == true'
state_is '.issues["3"].state == "closed"'

fx_restore develop
fx_set master BASE_BRANCH release
: > "$FAKE_GH_LOG"
fx_gate 7
expect_status 1
expect_output release
if jq -e 'select(.method != "GET")' "$FAKE_GH_LOG" >/dev/null 2>&1; then
  fail "the gate wrote to GitHub: $(jq -c 'select(.method != "GET")' "$FAKE_GH_LOG")"
fi
state_is '.pulls["7"].merged == false'

fx_restore repo
fx_pr 3 7 master
fx_gate 7 --dry-run
expect_status 1
expect_output "belongs on develop"

fx_restore repo
fx_set develop BASE_BRANCH release
fx_pr 3 7 develop
fx_gate 7 --dry-run
expect_status 0

fx_restore repo
fx_branch milestone-7 develop
fx_pr 3 8 milestone-7
fx_state '.issues["3"].milestone = {number: 7, title: "Seven"} | .issues["3"].labels = [{name: "risk:high"}, {name: "factory:review"}]'
fx_gate 8 --dry-run
expect_status 0
awk 'seen && /risk:high/ {found = 1} $0 == "flags for the milestone review:" {seen = 1} END {exit !found}' "$OUT" \
  || fail "no line with risk:high after the flags line"
