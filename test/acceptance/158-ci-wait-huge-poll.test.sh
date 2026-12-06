#!/usr/bin/env bash
# #158: Given FACTORY_CI_POLL with more than 9 digits, when ci-wait.sh waits between polls, then it asks sleep for
# 999999999 seconds or fewer, and for more than 0.
# The values are those of 158-lib.sh, and ones with leading zeros: 13 digits that make 5, and 11 zeros. sleep is
# a fake that logs its arguments and returns at once. Polls 1 and 2 see a run queued, and poll 3 sees it completed
# with success, so ci-wait.sh sleeps twice and exits 0. Each sleep's argument must be a whole number of seconds
# from 1 to 999999999.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
source "$(dirname "$0")/158-lib.sh"
ci_repo
workflows '["active"]'
runs_at 1 '[{"name": "check", "status": "queued", "conclusion": null}]'
runs_at 3 '[{"name": "check", "status": "completed", "conclusion": "success"}]'
for v in "${HUGE[@]}" 1234567890 9999999999 0000000000005 00000000000; do
  : > "$FX116/polls"
  fake_sleep
  STATUS=0
  (cd "$WORK" && PATH="$FX/158-sleep:$PATH" FACTORY_CI_POLL="$v" FACTORY_CI_WAIT=120 bash "$CIWAIT" 9) > "$OUT" 2>&1 \
    || STATUS=$?
  [ "$STATUS" = 0 ] || fail "with FACTORY_CI_POLL=$v, expected exit status 0, got $STATUS"
  [ "$(sleeps | wc -l | tr -d ' ')" -ge 1 ] || fail "with FACTORY_CI_POLL=$v, ci-wait.sh never called sleep"
  while IFS= read -r s; do
    [[ "$s" =~ ^[0-9]+$ ]] || fail "with FACTORY_CI_POLL=$v, ci-wait.sh asked sleep for '$s', not a whole number"
    d="${s#"${s%%[!0]*}"}"
    [ -n "$d" ] || fail "with FACTORY_CI_POLL=$v, ci-wait.sh asked sleep for 0 seconds"
    [ "${#d}" -le 9 ] || fail "with FACTORY_CI_POLL=$v, ci-wait.sh asked sleep for $s seconds, more than 999999999"
  done < <(sleeps)
done
exit 0
