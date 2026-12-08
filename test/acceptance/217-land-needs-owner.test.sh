#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: Given a PR that the gate sends to the owner, then land.sh prints LAND: NEEDS OWNER. The gate's reasons stay
# in the output, and land.sh runs the gate once.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
land_repo
play gate 1 2 "GATE: NEEDS OWNER" "- issue #5 isn't risk:low" "- touches the docs: docs/specs/x.md"
land 9
expect_status 4
expect_result "NEEDS OWNER"
expect_line "- issue #5 isn't risk:low"
expect_line "- touches the docs: docs/specs/x.md"
expect_calls "ci 9;gate 9;"
exit 0
