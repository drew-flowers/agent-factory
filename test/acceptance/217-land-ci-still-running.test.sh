#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: Given a PR whose CI is still running when ci-wait.sh stops waiting, then land.sh prints LAND: CI STILL
# RUNNING. ci-wait.sh's line stays in the output, and the gate doesn't run.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
land_repo
play ci 1 2 "CI still running: check (macos), lint"
land 9
expect_status 3
expect_result "CI STILL RUNNING"
expect_line "CI still running: check (macos), lint"
expect_calls "ci 9;"
exit 0
