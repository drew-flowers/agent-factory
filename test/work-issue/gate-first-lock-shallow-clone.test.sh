#!/usr/bin/env bash
# The gate's rule that the tests come before the code (#123), in a clone that holds only the newest commit of the
# base: the first lock's parent is an older commit of the base, which the clone lacks. The gate doesn't refuse a
# first lock that is on the base, and still refuses one that came after a code commit.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/123-lib.sh"
for c in on-base after-code; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    [ "$c" = on-base ] || code_commit a
    tests_commit; fx_lock_ref tag acceptance/5; code_commit b
    fx_pr_open 5 9
    g switch -q "$BRANCH"
    rebase_pr main
    WORK="$FX/shallow"
    git clone -q --depth 1 "file://$(cd "$ORIGIN" && { pwd -W 2>/dev/null || pwd; })" "$WORK" 2>/dev/null \
      || fail "git clone --depth 1"
    fx_gate 9 --dry-run
    if [ "$c" = on-base ]; then expect_status 0; expect_line "GATE: WOULD MERGE into main"; else expect_not_before_code; fi
  ) || { echo "case: $c" >&2; exit 1; }
done
exit 0
