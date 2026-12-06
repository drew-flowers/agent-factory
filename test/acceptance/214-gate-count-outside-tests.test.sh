#!/usr/bin/env bash
# #214: Given MAX_LINES=400, and a PR into the trunk with 300 changed lines in ACCEPTANCE_DIR and 401 changed
# lines elsewhere, when the gate runs, then it sends the PR to the owner. Its reason gives 401 as the count.
# The lines elsewhere are in one file, then in two.
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <name> <file> <lines> [<file> <lines>]...
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/214-lib.sh"
    fx_repo main on
    shift
    sized_pr main test/acceptance 300 "$@"
    fx_gate 9 --dry-run
    expect_one_owner_reason "- 401 changed lines is over the 400 limit"
  ) || fail "case $1"
}
run_case one-file code.txt 401
run_case two-files code.txt 200 src/more.txt 201
