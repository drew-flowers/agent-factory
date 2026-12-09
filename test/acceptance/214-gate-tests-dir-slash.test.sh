#!/usr/bin/env bash
# #214: Given ACCEPTANCE_DIR=test/acceptance/, with a slash at its end, then the gate counts the same as
# without the slash.
# The trunk's config sets ACCEPTANCE_DIR=test/acceptance/. Each case is a PR into the trunk with 300 changed
# lines in ACCEPTANCE_DIR and other lines elsewhere.
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <name> <lines elsewhere> <expected reason, or nothing> <file>
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/214-lib.sh"
    fx_repo main on
    fx_set main ACCEPTANCE_DIR test/acceptance/
    sized_pr main test/acceptance/ 300 "$4" "$2"
    fx_gate 9 --dry-run
    if [ -z "$3" ]; then expect_would_merge; else expect_one_owner_reason "$3"; fi
  ) || fail "case $1"
}
run_case under 150 "" code.txt
run_case over 401 "- 401 changed lines is over the 400 limit" code.txt
run_case acceptance-old 401 "- 401 changed lines is over the 400 limit" test/acceptance-old/old.test.sh
