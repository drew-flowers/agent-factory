#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #98: Given a run on the head that ended any way but success, neutral or skipped, with no details_url, then its
# line still names the run and its conclusion.
# "No details_url": the field is missing, null, or "". The run is "check macos", ended cancelled. Its line names
# both, and says nothing of "null".
source "$(dirname "$0")/../lib/factory.sh"
CIWAIT="$ROOT/skills/work-issue/tools/ci-wait.sh"
for u in missing null '""'; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    if [ "$u" = missing ]; then extra=""; else extra=", \"details_url\": $u"; fi
    fx_check_runs "$HEAD_SHA" '[{"name": "check macos", "status": "completed", "conclusion": "cancelled"'"$extra"'}]'
    STATUS=0; (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
    expect_status 1
    line="$(grep -F "check macos" "$OUT")" || fail "no line names 'check macos'"
    grep -qF cancelled <<<"$line" || fail "the line for 'check macos' doesn't name its conclusion: $line"
    ! grep -qF null <<<"$line" || fail "the line for 'check macos' says null: $line"
  ) || { echo "with details_url $u" >&2; exit 1; }
done
exit 0
