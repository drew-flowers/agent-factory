#!/usr/bin/env bash
# #214: Given ACCEPTANCE_DIR=test/acceptance, then changed lines in test/acceptance-old/ and in test/ count
# towards the limit.
# Each case is a PR into the trunk with 300 changed lines in ACCEPTANCE_DIR and 401 lines in the paths it
# names, so the gate's reason gives 401 as the count. Paths whose names start like ACCEPTANCE_DIR, or hold it
# lower down, are outside it too.
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <name> <file> <lines> [<file> <lines>]...
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/214-lib.sh"
    fx_repo main on
    grep -qx 'ACCEPTANCE_DIR=test/acceptance' "$WORK/.factory/config" || fail "the config doesn't set ACCEPTANCE_DIR=test/acceptance"
    shift
    sized_pr main test/acceptance 300 "$@"
    fx_gate 9 --dry-run
    expect_one_owner_reason "- 401 changed lines is over the 400 limit"
  ) || fail "case $1"
}
run_case acceptance-old test/acceptance-old/old.test.sh 401
run_case test test/helper.sh 401
run_case both test/acceptance-old/old.test.sh 200 test/helper.sh 201
run_case acceptance-file test/acceptance.sh 401
run_case acceptancex test/acceptancex/a.test.sh 401
run_case nested sub/test/acceptance/a.test.sh 401
