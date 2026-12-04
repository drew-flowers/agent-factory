#!/usr/bin/env bash
# #60: Given an issue with the branch acceptance/<N> on origin and no tag acceptance/<N>, when the gate judges its
# PR, then it refuses. Its reason says that no lock exists.
# The branch holds the issue's tests, as lock-tests.sh made it before tags. Amendment branches acceptance/5.1
# don't count either. The reason line names acceptance/5 and says it's missing or that nothing is locked.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g push -q origin HEAD:refs/heads/acceptance/5
fx_write_test 5 'exit 0 # amended'
fx_commit_here "Amend acceptance tests for #5"
g push -q origin HEAD:refs/heads/acceptance/5.1
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
[ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "setup: origin has a lock tag"
fx_gate 9 --dry-run
expect_status 1
expect_line "GATE: NOT READY"
grep -E '^- ' "$OUT" | grep -F 'acceptance/5' | grep -qiE 'missing|no acceptance tests locked|not locked|no lock' \
  || fail "no reason line says that acceptance/5 is missing: $(grep -E '^- ' "$OUT")"
exit 0
