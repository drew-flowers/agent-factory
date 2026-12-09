#!/usr/bin/env bash
# #177: Given a listed file, the comment lines before its first line that isn't a comment or blank give no
# finding. A shebang counts as a comment.
# Blank lines, lines of spaces and indented comments in the block too, and CRLF endings. A comment after the first
# line of code still gives a finding, and a file of comments alone gives none.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
listed_sh
fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' '# What the script does.' '' '   ' '  # An indented line.' \
  '#' '# usage: x.sh <a>' 'set -u' '# after code' 'echo done')"
run_rule
expect_status 1
expect_lines 1
expect_finding "$SH" 9

fx_file "$SH" "$(printf '%s\r\n' '' '#!/usr/bin/env bash' '# What the script does.' '' 'set -u' 'echo done')"
run_rule
expect_nothing

fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' '# Only comments.' '' '# And more.')"
run_rule
expect_nothing
exit 0
