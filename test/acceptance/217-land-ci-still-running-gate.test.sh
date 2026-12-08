#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: Given a PR whose gate says "CI still running", when land.sh runs, then it runs ci-wait.sh and then the gate
# again. It does this each time that the gate says so: here the gate says it three times. The gate may give other
# reasons in the same answer, and land.sh waits all the same, before it sorts the reasons.
# When a later wait ends with CI still running, or failed, land.sh stops there with that result.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
land_repo
play gate 1 1 "GATE: NOT READY" "- CI still running: check (ubuntu)"
play gate 2 1 "GATE: NOT READY" "- CI still running: check (macos)" "- no verdict for abc: run verify-pr"
play gate 3 1 "GATE: NOT READY" "- CI still running: lint"
play gate 4 0 "GATE: MERGED into milestone-9"
land 9
expect_status 0
expect_result MERGED
expect_calls "ci 9;gate 9;ci 9;gate 9;ci 9;gate 9;ci 9;gate 9;"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  play gate 1 1 "GATE: NOT READY" "- CI still running: check"
  play ci 2 2 "CI still running: check"
  land 9
  expect_status 3
  expect_result "CI STILL RUNNING"
  expect_calls "ci 9;gate 9;ci 9;"
) || exit 1
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  play gate 1 1 "GATE: NOT READY" "- CI still running: check"
  play ci 2 1 "CI failed: check (failure) https://github.com/o/r/actions/runs/1/job/2"
  land 9
  expect_status 2
  expect_result "CI FAILED"
  expect_calls "ci 9;gate 9;ci 9;"
) || exit 1
exit 0
