#!/usr/bin/env bash
# #469: the gate reads the check's results file when the check ends each of its lines with CRLF, as a check on
# Windows can. Given a PR whose trunk's check writes "pass <path>\r\n" for every file under test/, and no line with
# LF only, the gate merges the otherwise ready PR. Without its removal of the CRs from the results, it refuses with
# "locked test didn't run".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_check_script main '(cd "$1" && find test -type f | awk '"'"'{ printf "pass %s\r\n", $0 }'"'"') > "$FACTORY_RESULTS"
exit 0'
fx_pr 5 9
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
exit 0
