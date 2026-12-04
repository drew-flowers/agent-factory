#!/usr/bin/env bash
# #71: Given ACCEPTANCE_TESTS in the trunk's .factory/config, then the gate needs results only for locked files whose
# path matches it. If it isn't set, every locked file needs a result.
# The lock holds test/acceptance/5.test.sh and a fixture, test/acceptance/5-data.txt. The check reports only the
# test. With ACCEPTANCE_TESTS='\.test\.sh$' the gate merges. Unset, it refuses with "- locked test didn't run:" for
# the fixture. Set to a regex that also matches the fixture, it refuses the same way.
source "$(dirname "$0")/../lib/factory.sh"
check() { # <ACCEPTANCE_TESTS value, or "unset"> <expected status>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    [ "$1" = unset ] || fx_set main ACCEPTANCE_TESTS "'$1'"
    fx_check_script main "printf 'pass test/acceptance/5.test.sh\n' > \"\$FACTORY_RESULTS\"; exit 0"
    fx_issue_branch 5
    fx_write_test 5 'exit 0'
    printf 'data\n' > "$WORK/test/acceptance/5-data.txt"
    fx_commit_here "Add acceptance tests for #5"
    g tag acceptance/5; g push -q origin refs/tags/acceptance/5
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9 main
    fx_gate 9
    expect_status "$2"
    if [ "$2" = 0 ]; then
      state_is '.pulls["9"].merged == true'
    else
      expect_line "- locked test didn't run: test/acceptance/5-data.txt"
      grep -qF "didn't run: test/acceptance/5.test.sh" "$OUT" && fail "the gate says the reported test didn't run"
    fi
    exit 0
  ) || { echo "with ACCEPTANCE_TESTS: $1" >&2; exit 1; }
}
check '\.test\.sh$' 0
check unset 1
check '^test/' 1
exit 0
