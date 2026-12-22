#!/usr/bin/env bash
# #596: what proves a refactor issue's PR. Each acceptance test at the PR's head needs a pass line from the check, and
# the reason names each one with a fail line or no line. The verdict names the lock none.
source "$(dirname "$0")/596-lib.sh"
NEW=test/acceptance/3.test.sh

broken() { gc_file "$T1" '# FAILLINE'; gc_file "$T2" '# NOLINE'; }
red() { broken; gc_file check-fails yes; }
silent() { gc_file "$T1" '# NOLINE'; gc_file "$T2" '# NOLINE'; gc_file "$HELPER" '# NOLINE'; }
new_silent() { gc_file "$NEW" '# NOLINE'; }
quiet_helper() { gc_file "$HELPER" '# NOLINE'; }
change() { gc_file tool.sh 'echo a better tool'; }

rf_repo
for c in broken red silent new_silent quiet_helper change; do rf_head "$c" "$c"; done
gc_at start; gc_set ACCEPTANCE_TESTS "'\\.test\\.sh\$'"; gc_name filtered
quiet_helper; gc_name filtered-quiet
gc_save
body="$(rf_body "$T1" "$T2" "$HELPER" "$NEW")"

# proof <head> <main> <text>...: the PR is refused, with reasons that hold each <text>.
proof() {
  local head="$1" main="$2"
  shift 2
  ( rf_pr "$head" milestone-2 "$main" "$body"; fx_gate 9; rf_refused "$@" ) || { echo "in the case: $head" >&2; exit 1; }
}
proof broken start "didn't pass: $T1" "didn't run: $T2"
proof red start "didn't pass: $T1" "didn't run: $T2"
proof silent start "didn't run: $T1" "didn't run: $T2" "didn't run: $HELPER"
proof new_silent start "didn't run: $NEW"
# By default each file of ACCEPTANCE_DIR is a test. With ACCEPTANCE_TESTS set, only the files that it matches are.
proof quiet_helper start "didn't run: $HELPER"
rf_pr filtered-quiet milestone-2 filtered "$body"
fx_gate 9
rf_owner "$HELPER"
! grep -qF "didn't run" "$OUT" || fail "a file that ACCEPTANCE_TESTS doesn't match needs no result"

# verdict <lock>: a pass verdict for the head that names <lock> is refused.
for lock in acceptance/5 acceptance/5.1 acceptance/1; do
  ( rf_pr change; fx_verdicts 9 "factory-verdict: pass $HEAD_SHA $lock"; fx_gate 9; rf_refused "$lock" ) \
    || { echo "in the case: verdict $lock" >&2; exit 1; }
done
exit 0
