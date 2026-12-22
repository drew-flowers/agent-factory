#!/usr/bin/env bash
# #596: a refactor issue's PR that changes no file in ACCEPTANCE_DIR merges into its milestone branch on a pass, and
# the gate flags that the issue has no lock of its own. Into the trunk, that reason sends the PR to the owner.
source "$(dirname "$0")/596-lib.sh"
FLAG="issue #5 is a refactor with no lock of its own"
change() { gc_file tool.sh 'echo a better tool'; }
rf_repo
rf_head script change
gc_at on; change; gc_name on-script
gc_save

rf_pr script
fx_gate 9
rf_merged
[ "$(sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- ')" = "- $FLAG" ] \
  || fail "expected the one flag: $FLAG"
fx_comments 9 | grep '^"factory-flags:' | grep -qF "$FLAG" || fail "no factory-flags: comment with the flag"
state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'

rf_pr on-script main on
fx_gate 9
expect_one_owner_reason "- $FLAG"
rf_not_merged
exit 0
