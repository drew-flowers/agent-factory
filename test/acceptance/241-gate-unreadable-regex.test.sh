#!/usr/bin/env bash
# #241: Given PROTECTED='^(\.factory/' on the trunk, AUTO_MERGE=on, and a passing risk:low PR into the trunk that
# adds .factory/rules/x.sh, when the gate runs, then it doesn't merge, and a reason names PROTECTED.
# Given SUPPRESSIONS='shellcheck disable(' on the trunk, AUTO_MERGE=on, and a passing risk:low PR into the trunk that
# adds the line "# shellcheck disable=SC2086" to a.sh, when the gate runs, then it doesn't merge, and a reason
# names SUPPRESSIONS.
# Given each of these PRs into a milestone branch in place of the trunk, when the gate runs, then it merges and
# flags the same reason: one that names PROTECTED or SUPPRESSIONS.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/241-lib.sh"
source "$(dirname "$0")/30-lib.sh"

gc_repo on
gc_at start; gc_set PROTECTED "'^(\\.factory/'"; gc_name PROTECTED; gc_lock PROTECTED
mkdir -p "$WORK/.factory/rules"; printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/.factory/rules/x.sh"
gc_name PROTECTED-change
gc_at start; gc_set SUPPRESSIONS "'shellcheck disable('"; gc_name SUPPRESSIONS; gc_lock SUPPRESSIONS
printf '%s\n' "$SUP_LINE" > "$WORK/a.sh"
gc_name SUPPRESSIONS-change
gc_save

for s in PROTECTED SUPPRESSIONS; do
  ( gc_pr "$s" "$s-lock" "$s-change"
    fx_gate 9
    expect_not_merged_naming "$s"
  ) || { echo "in the case: $s into the trunk" >&2; exit 1; }
  ( gc_pr "$s" "$s-lock" "$s-change" milestone-2
    fx_gate 9
    expect_merged_flagging "$s"
  ) || { echo "in the case: $s into milestone-2" >&2; exit 1; }
done
exit 0
