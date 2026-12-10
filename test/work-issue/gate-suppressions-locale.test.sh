#!/usr/bin/env bash
# The gate matches SUPPRESSIONS in the caller's locale (#178, past its acceptance tests). In a UTF-8 locale, a
# character outside ASCII is one character to the regex, so '.' and [[:alpha:]] match it and '..' doesn't. In the C
# locale it is its bytes, so '..' matches it.
# Each case: a risk:low PR into the trunk, with AUTO_MERGE=on, adds the line "x ä" to a.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/175-lib.sh"
source "$(dirname "$0")/../acceptance/30-lib.sh"
loc="$(locale -a 2>/dev/null | grep -iE '^(C|en_US)\.utf-?8$' | head -n 1)"
[ -n "$loc" ] || fail "no UTF-8 locale on this machine: locale -a lists none of C.UTF-8 or en_US.UTF-8"
# The test's own greps read the gate's output byte by byte.
export LC_ALL=C
# ä in UTF-8, as bytes, so this file stays ASCII.
line="x $(printf '\303\244')"
# The fixture: for each SUPPRESSIONS, a commit of main named by its number, with the PR's commits on it.
regexes=('^x .$' '^x [[:alpha:]]$' '^x ..$')
gc_repo on
for i in 0 1 2; do
  gc_at start; gc_set SUPPRESSIONS "'${regexes[$i]}'"; gc_name "r$i"; gc_lock "r$i"
  gc_file a.sh "$line"; gc_name "r$i-add"
done
gc_save
# run_case <locale> <SUPPRESSIONS> <yes|no>: with the gate in <locale>, the added line counts as a suppression, or
# doesn't.
run_case() {
  local i
  for i in 0 1 2; do [ "${regexes[$i]}" != "$2" ] || break; done
  gc_pr "r$i" "r$i-lock" "r$i-add"
  LC_ALL="$1" fx_gate 9 --dry-run
  if [ "$3" = yes ]; then
    expect_status 2
    expect_line "GATE: NEEDS OWNER"
    grep -E '^- ' "$OUT" | grep -i 'suppression' | grep -qF "a.sh:1: $line" \
      || fail "no reason names the suppression a.sh:1: $line"
  else
    expect_no_suppression
  fi
}
# in_case <locale> <SUPPRESSIONS> <yes|no>: run_case, naming the case if it fails.
in_case() { ( run_case "$@" ) || { echo "in the case: LC_ALL=$1 SUPPRESSIONS=$2" >&2; exit 1; }; }
in_case "$loc" '^x .$' yes
in_case "$loc" '^x [[:alpha:]]$' yes
in_case "$loc" '^x ..$' no
in_case C '^x ..$' yes
in_case C '^x .$' no
exit 0
