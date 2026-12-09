#!/usr/bin/env bash
# #172: Given a covered file whose name has a space or starts with a dash, when it holds a match, then the printed
# line names the file as git names it.
# "As git names it": the path from the checkout's root that git ls-files prints.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/172-lib.sh"
fx_bans_repo
fx_bans "$BAN_MF"
fx_tracked 'my file.sh' 'echo a' "$MF -t x"
fx_tracked '-e.sh' "$MF -t x"
fx_tracked 'sub dir/--n.sh' 'echo a' 'echo b' "$MF -t x"
fx_bans_run
expect_status 1
expect_lines 3
expect_finding "my file.sh:2: " "a while read loop"
expect_finding "-e.sh:1: " "a while read loop"
expect_finding "sub dir/--n.sh:3: " "a while read loop"
exit 0
