#!/usr/bin/env bash
# #178: An added line that matches SUPPRESSIONS counts as a suppression even when it holds bytes that aren't valid
# UTF-8, and the gate runs in a UTF-8 locale.
# A risk:low PR into the trunk, with AUTO_MERGE=on, adds to a.sh the suppression line with the byte 0xff after it,
# under SUPPRESSIONS='shellcheck disable', so the gate would merge the PR if it missed the line.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/175-lib.sh"
loc="$(locale -a 2>/dev/null | grep -iE '^(C|en_US)\.utf-?8$' | head -n 1)"
[ -n "$loc" ] || fail "no UTF-8 locale on this machine: locale -a lists none of C.UTF-8 or en_US.UTF-8"
# The test's own greps read the gate's output byte by byte.
export LC_ALL=C
fx_repo main on
fx_suppressions "'shellcheck disable'"
fx_pr 5 9
fx_pr_change 5 9 a.sh "$SUP_LINE $(printf '\377')"
LC_ALL="$loc" fx_gate 9 --dry-run
expect_status 2
expect_line "GATE: NEEDS OWNER"
expect_suppression_reason "$OUT"
exit 0
