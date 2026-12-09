#!/usr/bin/env bash
# #214: Given a changed file whose path matches IGNORE_SIZE, then its lines still don't count.
# Each case is a PR into the trunk with 300 changed lines in ACCEPTANCE_DIR, big.lock with 450 lines, which the
# config's IGNORE_SIZE matches, and other lines elsewhere.
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <name> <lines elsewhere> <expected reason, or nothing>
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/214-lib.sh"
    fx_repo main on
    grep -q '^IGNORE_SIZE=.*\\\.lock' "$WORK/.factory/config" || fail "the config's IGNORE_SIZE doesn't name .lock"
    sized_pr main test/acceptance 300 big.lock 450 code.txt "$2"
    fx_gate 9 --dry-run
    if [ -z "$3" ]; then expect_would_merge; else expect_one_owner_reason "$3"; fi
  ) || fail "case $1"
}
run_case under 150 ""
run_case over 401 "- 401 changed lines is over the 400 limit"
