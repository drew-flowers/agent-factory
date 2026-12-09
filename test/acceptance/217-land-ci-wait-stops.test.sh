#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: Given any other stop of ci-wait.sh, such as a bad setting, then land.sh prints ci-wait.sh's message and LAND:
# REFUSED. "Any other stop": exit 3, exit 1 with no failed run, such as a PR it can't read, and any other status,
# such as 4, 126, 127 and 130. The gate doesn't run. The last case is a real ci-wait.sh with a bad setting.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
for rc in 1 3 4 64 126 127 130 255; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/217-lib.sh"
    land_repo
    play ci 1 "$rc" "FACTORY_CI_WAIT must be a whole number of seconds, not: abc"
    land 9
    expect_status 1
    expect_result REFUSED
    expect_line "FACTORY_CI_WAIT must be a whole number of seconds, not: abc"
    expect_calls "ci 9;"
  ) || { echo "with ci-wait.sh's exit status $rc" >&2; exit 1; }
done
fx_repo main off
fx_pr 5 9
LAND_DIR="$FX/land"
mkdir -p "$LAND_DIR"
cp "$LAND_TOOLS/land.sh" "$LAND_TOOLS/ci-wait.sh" "$LAND_TOOLS/trunk.sh" "$LAND_TOOLS/merge-gate.sh" "$LAND_DIR/"
STATUS=0
(cd "$WORK" && FACTORY_CI_WAIT=abc bash "$LAND_DIR/land.sh" 9) > "$OUT" 2>&1 || STATUS=$?
expect_status 1
expect_output "FACTORY_CI_WAIT"
[ "$(tail -n 1 "$OUT")" = "LAND: REFUSED" ] || fail "the last line isn't 'LAND: REFUSED'"
exit 0
