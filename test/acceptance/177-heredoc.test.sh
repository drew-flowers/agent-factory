#!/usr/bin/env bash
# #177: Given a listed shell script, a line that starts with `#` inside a here-document gives no finding.
# Quoted and backslashed words, <<- with tabs, a space before the word, two here-documents on one line, and a line
# of the word with spaces before it, which doesn't end a << here-document. A here-string isn't a here-document, so
# the comment after it gives a finding, as does a comment after a here-document ends.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
listed_sh
fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' 'set -u' \
  'cat <<EOF' '# not a comment' '  EOF' '# still in it' 'EOF' \
  "cat <<'HOOK' > x" '#!/bin/sh' '# nor this' 'HOOK' \
  'cat <<-"END"' '	# tab-indented' '	END' \
  'f() {' '  cat <<A; cat <<\B' '# first' 'A' '# second' 'B' '}' \
  'cat << C' '  # spaced' 'C' \
  'x="$(cat <<< "a")"' '# after a here-string' 'echo "$x"' \
  '# after the here-documents' 'echo done')"
run_rule
expect_status 1
expect_lines 2
expect_finding "$SH" 26
expect_finding "$SH" 28
exit 0
