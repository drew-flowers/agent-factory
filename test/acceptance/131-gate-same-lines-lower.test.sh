#!/usr/bin/env bash
# #131: Given a file of identical lines, and an H1 that adds a line, when H2 adds the same line 5 lines lower,
# then the gate doesn't carry the verdict over.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/131-lib.sh"
fx_repo main on
same_lines 30 > "$WORK/settings.conf"
h1 settings.conf 10 'y = 2'
instead_of_h1
add_line settings.conf 15 'y = 2'
h2
same_short_patch
expect_no_carry
exit 0
