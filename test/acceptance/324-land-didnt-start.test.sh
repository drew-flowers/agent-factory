#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #324: Given a PR whose earlier head had a CI run, when no run starts on the head within FACTORY_CI_START seconds,
# then land.sh reports CI FAILED.
# land.sh runs with the real ci-wait.sh beside it, FACTORY_CI_START=3, FACTORY_CI_POLL=1 and FACTORY_CI_WAIT=120.
# The earlier head is the commit before the head. "Reports CI FAILED": it exits 2, as its own comment gives for CI
# FAILED, its last line is "LAND: CI FAILED", and it doesn't run the gate.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
source "$(dirname "$0")/324-lib.sh"
land_repo
ci_gh
fx_pr 5 9
cp "$LAND_TOOLS/ci-wait.sh" "$(dirname "$LAND")/ci-wait.sh"
ran "$(git -C "$ORIGIN" rev-parse "$HEAD_SHA^")" "$BRANCH"
export FACTORY_CI_START=3 FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120
land 9
expect_status 2
expect_result "CI FAILED"
expect_calls ""
exit 0
