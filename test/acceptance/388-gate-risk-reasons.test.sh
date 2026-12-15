#!/usr/bin/env bash
# #388: Given a PR whose issue has the label risk:high, and no risk:low, and a "## Risk" section with the lines "A"
# and "B":
# - Into a milestone branch, the gate merges the PR, and gives the two flags "issue #5 is risk:high: A" and
#   "issue #5 is risk:high: B", and no flag "issue #5 isn't risk:low". The factory-flags: comment on the PR quotes
#   the same two flags, joined with "; ".
# - Into the trunk, with AUTO_MERGE=on, the gate sends the PR to the owner, with the same two lines as its reasons,
#   and no reason "issue #5 isn't risk:low".
# Given a risk:high issue whose body names no reason, the flag is "issue #5 is risk:high and names no reason". The
# cases: the issue has no body, an empty body, a body with no "## Risk" section, and a "## Risk" section with no
# non-empty line, ended by another section, or at the end of the body with and without a newline after its heading.
# Each is into milestone-2, and the first also into the trunk, where it is the one reason to send the PR to the owner.
source "$(dirname "$0")/388-lib.sh"
rr_fixture

body=$'## Goal\nA goal.\n\n## Risk\n- A\n- B\n\n## Docs\n- `docs/specs/x.md`\n'

rr_pr milestone-2 "$body"
fx_gate 9
rr_expect_flags milestone "issue #5 is risk:high: A" "issue #5 is risk:high: B"
expect_line "GATE: MERGED into milestone-2"
state_is '.pulls["9"].merged == true'
rr_expect_no_low
comments="$(jq -r '(.comments["9"] // [])[] | .body | select(startswith("factory-flags:"))' "$FAKE_GH_STATE")"
[ "$(grep -c '^factory-flags:' <<<"$comments")" = 1 ] || fail "expected one factory-flags: comment, got: $comments"
quoted="${comments#factory-flags: }"; quoted="${quoted%; }"; quoted="${quoted%;}"
nl=$'\n'; quoted="${quoted//; /$nl}"
[ "$quoted" = $'issue #5 is risk:high: A\nissue #5 is risk:high: B' ] \
  || fail "expected the factory-flags: comment to quote the two flags, got: $comments"

rr_pr main "$body"
fx_gate 9 --dry-run
expect_status 2
expect_line "GATE: NEEDS OWNER"
reasons="$(grep -E '^- ' "$OUT")"
[ "$reasons" = $'- issue #5 is risk:high: A\n- issue #5 is risk:high: B' ] \
  || fail "expected the two reasons of the Risk section, got: $reasons"
rr_expect_no_low

# no_reason <case> <body>: into milestone-2, the one flag says that the issue names no reason.
no_reason() {
  rr_pr milestone-2 "$2"
  fx_gate 9 --dry-run
  rr_expect_flags "$1" "issue #5 is risk:high and names no reason"
  rr_expect_no_low
}
no_reason no-body -
no_reason empty-body ""
no_reason no-section $'## Goal\nA goal.\n\n## Docs\n- `docs/specs/x.md`\n'
no_reason empty-section $'## Goal\nA goal.\n\n## Risk\n\n\n## Docs\n- `docs/specs/x.md`\n'
no_reason section-at-end $'## Goal\nA goal.\n\n## Risk\n\n'
no_reason heading-at-end $'## Goal\nA goal.\n\n## Risk'

rr_pr main -
fx_gate 9 --dry-run
expect_one_owner_reason "- issue #5 is risk:high and names no reason"
exit 0
