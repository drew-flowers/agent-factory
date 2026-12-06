#!/usr/bin/env bash
# #175: Given SUPPRESSIONS='shellcheck disable' on the trunk, AUTO_MERGE=on, and a passing risk:low PR into the
# trunk that adds the line "# shellcheck disable=SC2086" to a.sh, when the gate runs, then it doesn't merge, and
# its reason names the suppression and a.sh.
# A second case adds the line in the middle of an a.sh that the trunk already has, with CRLF line endings.
source "$(dirname "$0")/../lib/factory.sh"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/175-lib.sh"
  fx_repo main on
  fx_suppressions "'shellcheck disable'"
  fx_pr 5 9
  fx_pr_change 5 9 a.sh "$SUP_LINE"
  fx_gate 9
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  state_is '.pulls["9"].merged == false'
  expect_suppression_reason "$OUT"
  [ "$(grep -cE '^- ' "$OUT")" = 1 ] || fail "expected one reason"
) || { echo "in the case: a new a.sh" >&2; exit 1; }
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/175-lib.sh"
  fx_repo main on
  fx_suppressions "'shellcheck disable'"
  fx_on main
  printf 'echo one\r\necho two\r\n' > "$WORK/a.sh"
  fx_commit main "Add a.sh"
  fx_pr 5 9
  fx_pr_change 5 9 a.sh "$(printf 'echo one\r\n%s\r\necho two\r' "$SUP_LINE")"
  fx_gate 9
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  state_is '.pulls["9"].merged == false'
  expect_suppression_reason "$OUT"
) || { echo "in the case: a line added inside a.sh" >&2; exit 1; }
exit 0
