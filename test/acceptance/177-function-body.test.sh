#!/usr/bin/env bash
# #177: Given a listed shell script with a whole-line comment inside a function body, when the rule runs, then it
# prints `<file>:<line>: comment: ` and a fix that says to make a rule a check, point a decision to its ADR, or
# move an interface to the top of the file or above its function, and exits 1.
# Both forms of function, and a comment indented with a tab.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
listed_sh
fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' '# What the script does.' 'set -u' '' \
  '# f: what f does.' 'f() {' '  local x=1' '  # a comment in a body' '  echo "$x"' '}' '' \
  'function g {' '	# a comment after a tab' '  echo g' '}')"
run_rule
expect_status 1
expect_lines 2
expect_finding "$SH" 8
expect_finding "$SH" 13
fix="$(sed -n 1p "$OUT.stdout")"
fix="${fix#"$SH:8: comment: "}"
[ -n "$fix" ] || fail "the finding names no fix"
for word in check ADR interface "top of the file" function; do
  case "$fix" in *"$word"*) ;; *) fail "the fix doesn't say '$word': $fix" ;; esac
done
[ "$(sed -n 2p "$OUT.stdout")" = "$SH:13: comment: $fix" ] || fail "the two findings name different fixes"
exit 0
