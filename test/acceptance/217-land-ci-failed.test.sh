#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: Given a PR whose CI fails, when land.sh runs, then it prints the link of each run that failed, and LAND: CI
# FAILED. It doesn't run the gate.
# A run that GitHub cancelled before a runner took it fails the PR's CI too, and its link is there to re-run it.
# Two failed runs: each link is in the output. Then a real ci-wait.sh stands behind land.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
land_repo
play ci 1 1 "CI failed: check macos (cancelled) https://github.com/o/r/actions/runs/11/job/21" \
  "CI failed: lint (failure) https://github.com/o/r/actions/runs/12/job/22"
land 9
expect_status 2
expect_result "CI FAILED"
expect_output "https://github.com/o/r/actions/runs/11/job/21"
expect_output "https://github.com/o/r/actions/runs/12/job/22"
expect_calls "ci 9;"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  fx_pr 5 9
  cp "$LAND_TOOLS/ci-wait.sh" "$FX/land/ci-wait.sh"
  fx_check_runs "$HEAD_SHA" '[{"name": "check macos", "status": "completed", "conclusion": "cancelled",
      "details_url": "https://github.com/o/r/actions/runs/31/job/41"},
    {"name": "check", "status": "completed", "conclusion": "success"}]'
  land 9
  expect_status 2
  expect_result "CI FAILED"
  grep -F "check macos" "$OUT" | grep -qF "runs/31/job/41" || fail "no line has the run and its link"
  expect_calls ""
) || exit 1
exit 0
