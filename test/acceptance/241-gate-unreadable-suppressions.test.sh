#!/usr/bin/env bash
# #241: Given SUPPRESSIONS='shellcheck disable(' on the trunk, AUTO_MERGE=on, and a passing risk:low PR into the trunk that
# adds the line "# shellcheck disable=SC2086" to a.sh, when the gate runs, then it doesn't merge, and a reason names SUPPRESSIONS.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/241-lib.sh"
unreadable_case SUPPRESSIONS main
fx_gate 9
expect_not_merged_naming SUPPRESSIONS
