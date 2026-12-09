#!/usr/bin/env bash
# #321: The gate doesn't count changed lines (ADR 0041).
# - A ready risk:low PR into the trunk with AUTO_MERGE=on, which changes 1,000 lines outside ACCEPTANCE_DIR: the gate
#   merges it, and its output names no reason about size.
# - A ready PR into a milestone branch that changes 1,000 lines: the gate merges it and adds no flag about size.
# - A trunk .factory/config that still sets MAX_LINES=10, with IGNORE_SIZE='' or IGNORE_SIZE='[': the gate ignores
#   both settings, and gives no reason that names them.
source "$(dirname "$0")/../lib/factory.sh"

# no_size_reason: the gate's output names no reason about size, and neither setting.
no_size_reason() {
  ! grep -qiE 'MAX_LINES|IGNORE_SIZE|changed lines|lines? limit|over the [0-9]+ limit|size' "$OUT" \
    || fail "the gate's output names a reason about size: $(grep -iE 'MAX_LINES|IGNORE_SIZE|lines|size' "$OUT")"
}

( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_pr 5 9
  fx_pr_change 5 9 big.txt "$(fx_lines 1000)"
  fx_gate 9
  expect_status 0
  expect_line "GATE: MERGED into main"
  state_is '.pulls["9"].merged == true'
  no_size_reason
) || { echo "in the case: 1,000 lines into the trunk" >&2; exit 1; }

( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main off
  fx_branch milestone-2
  fx_pr 5 9 milestone-2
  fx_pr_change 5 9 big.txt "$(fx_lines 1000)"
  # fx_pr_change reopens the PR into main, so point it back at the milestone branch.
  fx_state '.issues["5"].milestone = {number: 2, title: "Two"} | .pulls["9"].base.ref = "milestone-2"'
  fx_gate 9
  expect_status 0
  expect_line "GATE: MERGED into milestone-2"
  state_is '.pulls["9"].merged == true'
  state_is '.issues["5"].labels | map(.name) | index("factory:flagged") == null'
  ! grep -qx 'flags for the milestone review:' "$OUT" || fail "the gate flagged the PR"
  no_size_reason
  ! fx_comments 9 | grep -q '^"factory-flags:' || fail "the gate posted a factory-flags: comment"
) || { echo "in the case: 1,000 lines into a milestone branch" >&2; exit 1; }

for ignore in "''" "'['"; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_set main MAX_LINES 10
    fx_set main IGNORE_SIZE "$ignore"
    fx_pr 5 9
    fx_pr_change 5 9 big.txt "$(fx_lines 50)"
    fx_gate 9
    expect_status 0
    expect_line "GATE: MERGED into main"
    state_is '.pulls["9"].merged == true'
    no_size_reason
  ) || { echo "in the case: MAX_LINES=10 and IGNORE_SIZE=$ignore on the trunk" >&2; exit 1; }
done
exit 0
