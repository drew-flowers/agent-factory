#!/usr/bin/env bash
# #178: SUPPRESSIONS matches the text of each added line as it is in the file, so a regex anchored with ^ and $
# works as on the line itself. A CR at the end of a line doesn't count.
# A risk:low PR into the trunk, with AUTO_MERGE=on, adds the suppression line as the whole of a.sh, with an LF line
# ending and, in a second case, a CRLF one. SUPPRESSIONS is the line itself, anchored with ^ and $.
source "$(dirname "$0")/../lib/factory.sh"
for ending in lf crlf; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/175-lib.sh"
    fx_repo main on
    fx_suppressions "'^$SUP_LINE\$'"
    fx_pr 5 9
    line="$SUP_LINE"; [ "$ending" = lf ] || line="$line"$'\r'
    fx_pr_change 5 9 a.sh "$line"
    fx_gate 9 --dry-run
    expect_status 2
    expect_line "GATE: NEEDS OWNER"
    expect_suppression_reason "$OUT"
  ) || { echo "in the case: $ending" >&2; exit 1; }
done
exit 0
