#!/usr/bin/env bash
# #158: Given a value that isn't a run of digits, then ci-wait.sh refuses it as before.
# For FACTORY_CI_WAIT and FACTORY_CI_POLL, each value of NOT_DIGITS in 158-lib.sh: ci-wait.sh exits 3 and names
# the setting. The head's one run has ended success, so a script that took the value would exit 0.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
source "$(dirname "$0")/158-lib.sh"
ci_repo
workflows '["active"]'
fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"}]'
for name in FACTORY_CI_WAIT FACTORY_CI_POLL; do
  for v in "${NOT_DIGITS[@]}"; do
    STATUS=0
    (cd "$WORK" && env FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 "$name=$v" bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
    [ "$STATUS" = 3 ] || fail "with $name='$v', expected exit status 3, got $STATUS"
    grep -qF "$name" "$OUT" || fail "with $name='$v', the refusal doesn't name $name"
  done
done
exit 0
