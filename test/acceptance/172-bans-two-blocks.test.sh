#!/usr/bin/env bash
# #172: Given two blocks with a blank line between them, each with its own in: and use:, when each ban matches a
# file it covers, then bans.sh prints each match with the use: text of its own block.
# The second use: text holds characters that a printf format, sed or the shell would change. Each file also
# holds the other ban's text, which the other block doesn't cover, so neither block uses the other's in:.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/172-lib.sh"
# shellcheck disable=SC2016 # The $ and backticks are text for bans.sh to print as they are.
use2='the logger & not print/printf \1 %s $HOME `x` 50%'
fx_bans_repo
fx_bans "$(printf '%s\n\n%s\n%s\n%s' "$BAN_MF" 'ban: \bprint\(' 'in: \.py$' "use: $use2")"
fx_tracked a.sh 'echo start' "$MF -t x" 'print("x")'
fx_tracked lib/b.py 'import os' 'x = 1' 'print(x)' "$MF = 2"
fx_bans_run
expect_status 1
expect_lines 2
expect_finding "a.sh:2: " "a while read loop"
expect_finding "lib/b.py:3: " "$use2"
exit 0
