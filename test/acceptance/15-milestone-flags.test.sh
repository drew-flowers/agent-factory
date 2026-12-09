#!/usr/bin/env bash
# #15: Given the develop repo, and issue #N is risk:high in milestone 7, when the gate runs on a ready PR into
# milestone-7, then it exits 0. The milestone-7 branch starts from develop. After the line
# "flags for the milestone review:", its output has a line that contains risk:high.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_branch milestone-7 develop
fx_pr 3 8 milestone-7
fx_state '.issues["3"].milestone = {number: 7, title: "Seven"} | .issues["3"].labels = [{name: "risk:high"}, {name: "factory:review"}]'
fx_gate 8 --dry-run
expect_status 0
awk 'seen && /risk:high/ {found = 1} $0 == "flags for the milestone review:" {seen = 1} END {exit !found}' "$OUT" \
  || fail "no line with risk:high after the flags line"
