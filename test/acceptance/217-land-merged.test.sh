#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: Given a PR whose CI passes and that the gate merges, when land.sh <PR> runs, then it prints LAND: MERGED and
# exits 0. It waits for CI first, then runs the gate, each with the PR's number. A PR that the gate finds merged
# already counts too, and the gate's flags for the milestone review stay in the output.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
land_repo
play ci 1 0 "CI passed on abc"
play gate 1 0 "GATE: MERGED into milestone-9"
land 9
expect_status 0
expect_result MERGED
expect_calls "ci 9;gate 9;"
expect_line "CI passed on abc"
expect_line "GATE: MERGED into milestone-9"
grep -q "BESIDE" "$OUT" && fail "ran the gate beside land.sh"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  play gate 1 0 "flags for the milestone review:" "- issue #5 has no locked tests" "GATE: ALREADY MERGED"
  land 12
  expect_status 0
  expect_result MERGED
  expect_calls "ci 12;gate 12;"
  expect_line "- issue #5 has no locked tests"
) || exit 1
exit 0
