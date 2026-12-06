#!/usr/bin/env bash
# #214: Given a PR into a milestone branch, then the gate uses the same count for the size flag.
# Each case is a PR into milestone-2 with 300 changed lines in ACCEPTANCE_DIR and other lines elsewhere. The gate
# merges it, and flags its size only when the lines elsewhere are over MAX_LINES=400.
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <name> <lines elsewhere> <expected flag, or nothing>
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/214-lib.sh"
    fx_repo main off
    fx_branch milestone-2
    sized_pr milestone-2 test/acceptance 300 code.txt "$2"
    milestone_pr
    fx_gate 9
    expect_status 0
    expect_line "GATE: MERGED into milestone-2"
    state_is '.pulls["9"].merged == true'
    flags="$(sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- ' | sed 's/[[:space:]]*$//')"
    [ "$flags" = "$3" ] || fail "expected the flags \"$3\", got: $flags"
  ) || fail "case $1"
}
run_case under 150 ""
run_case over 401 "- 401 changed lines is over the 400 limit"
