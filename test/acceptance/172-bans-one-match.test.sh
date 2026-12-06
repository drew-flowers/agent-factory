#!/usr/bin/env bash
# #172: Given a .factory/bans with the block `ban: \bmapfile\b`, `in: \.sh$`, `use: a while read loop`, and a
# tracked file a.sh whose line 3 holds `mapfile -t x`, when bans.sh <checkout> runs, then it prints one line that
# starts with `a.sh:3: ` and ends with `a while read loop`, and exits 1.
# bans.sh runs from another folder, so it reads the checkout it's given, not the current one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/172-lib.sh"
fx_bans_repo
fx_bans "$BAN_MF"
fx_tracked a.sh '#!/usr/bin/env bash' 'echo start' "$MF -t x" 'echo done'
fx_bans_run
expect_status 1
expect_lines 1
expect_finding "a.sh:3: " "a while read loop"
exit 0
