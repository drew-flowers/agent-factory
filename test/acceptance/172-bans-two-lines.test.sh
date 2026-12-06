#!/usr/bin/env bash
# #172: Given a ban that matches two lines of one file, then bans.sh prints a line for each, with each line's
# number.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/172-lib.sh"
fx_bans_repo
fx_bans "$BAN_MF"
fx_tracked a.sh '#!/usr/bin/env bash' "$MF -t x < a" 'echo one' 'echo two' "  $MF y < b" 'echo end'
fx_bans_run
expect_status 1
expect_lines 2
expect_finding "a.sh:2: " "a while read loop"
expect_finding "a.sh:5: " "a while read loop"
exit 0
