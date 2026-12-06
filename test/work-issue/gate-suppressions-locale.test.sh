#!/usr/bin/env bash
# The gate matches SUPPRESSIONS in the caller's locale (#178, past its acceptance tests). In a UTF-8 locale, a
# character outside ASCII is one character to the regex, so '.' and [[:alpha:]] match it and '..' doesn't. In the C
# locale it is its bytes, so '..' matches it.
# Each case: a risk:low PR into the trunk, with AUTO_MERGE=on, adds the line "x ä" to a.sh.
source "$(dirname "$0")/../lib/factory.sh"
loc="$(locale -a 2>/dev/null | grep -iE '^(C|en_US)\.utf-?8$' | head -n 1)"
[ -n "$loc" ] || fail "no UTF-8 locale on this machine: locale -a lists none of C.UTF-8 or en_US.UTF-8"
# ä in UTF-8, as bytes, so this file stays ASCII.
line="x $(printf '\303\244')"
# run_case <locale> <SUPPRESSIONS> <yes|no>: with the gate in <locale>, the added line counts as a suppression, or
# doesn't.
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/../acceptance/175-lib.sh"
    # The test's own greps read the gate's output byte by byte.
    export LC_ALL=C
    fx_repo main on
    fx_suppressions "'$2'"
    fx_pr 5 9
    fx_pr_change 5 9 a.sh "$line"
    LC_ALL="$1" fx_gate 9 --dry-run
    if [ "$3" = yes ]; then
      expect_status 2
      expect_line "GATE: NEEDS OWNER"
      grep -E '^- ' "$OUT" | grep -i 'suppression' | grep -qF "a.sh:1: $line" \
        || fail "no reason names the suppression a.sh:1: $line"
    else
      expect_no_suppression
    fi
  ) || { echo "in the case: LC_ALL=$1 SUPPRESSIONS=$2" >&2; exit 1; }
}
run_case "$loc" '^x .$' yes
run_case "$loc" '^x [[:alpha:]]$' yes
run_case "$loc" '^x ..$' no
run_case C '^x ..$' yes
run_case C '^x .$' no
exit 0
