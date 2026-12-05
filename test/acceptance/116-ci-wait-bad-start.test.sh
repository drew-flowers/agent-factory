#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #116: Given FACTORY_CI_START that isn't a whole number of seconds, when ci-wait.sh runs, then it exits 3, as for
# its other settings.
# "Isn't a whole number": letters, a decimal, a sign, white space around a number, hex, an exponent, a unit, a digit
# that isn't ASCII, a byte that isn't valid UTF-8, and a control character or a newline after a number. The repo
# has CI, and the head's one run has ended success, so a script that ignored FACTORY_CI_START would exit 0.
# A leading zero is still a whole number: with it, the script exits 0.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
ci_repo
workflows '["active"]'
fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"}]'
for v in abc 2.5 -3 +3 " 3" "3 " 0x10 1e3 3s "٣" $'\xff' $'3\t' $'3\x01' $'3\n'; do
  STATUS=0
  (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 FACTORY_CI_START="$v" bash "$CIWAIT" 9) > "$OUT" 2>&1 \
    || STATUS=$?
  [ "$STATUS" = 3 ] || fail "with FACTORY_CI_START='$v', expected exit status 3, got $STATUS"
done
STATUS=0
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 FACTORY_CI_START=08 bash "$CIWAIT" 9) > "$OUT" 2>&1 \
  || STATUS=$?
expect_status 0
exit 0
