#!/usr/bin/env bash
# #175: Given SUPPRESSIONS that is empty or not set on the trunk, then the gate gives no reason about a
# suppression. Each case is a passing risk:low PR into the trunk, with AUTO_MERGE=on, that adds the line
# "# shellcheck disable=SC2086" to a.sh, so the gate would merge it.
# Empty: SUPPRESSIONS=, SUPPRESSIONS='' and SUPPRESSIONS="". Not set: no SUPPRESSIONS line, and also no line while
# the caller's shell sets SUPPRESSIONS, which doesn't count, since the gate reads its settings from the trunk.
source "$(dirname "$0")/../lib/factory.sh"
# run_case <name> [value]: no value means no SUPPRESSIONS line.
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/175-lib.sh"
    name="$1"; shift
    fx_repo main on
    fx_suppressions "$@"
    fx_pr 5 9
    fx_pr_change 5 9 a.sh "$SUP_LINE"
    [ "$name" != caller ] || export SUPPRESSIONS='shellcheck disable'
    fx_gate 9 --dry-run
    expect_status 0
    expect_line "GATE: WOULD MERGE into main"
    expect_no_suppression
  ) || { echo "in the case: $1" >&2; exit 1; }
}
run_case bare ""
run_case single "''"
run_case double '""'
run_case unset
run_case caller
exit 0
