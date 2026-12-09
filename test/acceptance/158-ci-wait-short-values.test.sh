#!/usr/bin/env bash
# #158: Given a value of 9 digits or fewer, with or without leading zeros, then ci-wait.sh uses it as before.
# FACTORY_CI_WAIT: with a run that never finishes and FACTORY_CI_POLL=1, 2 and 000000002 give up with exit 2 after
# about 2 seconds. 999999999 waits through 3 polls for runs that then succeed, and exits 0.
# FACTORY_CI_POLL: sleep, a fake that logs its arguments, is asked for that many seconds: 7 and 000000007 ask for
# 7, 999999999 for 999999999, and 0 and 000000000 for 1, as before. A leading zero isn't octal.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
source "$(dirname "$0")/158-lib.sh"
ci_repo
workflows '["active"]'
fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "queued", "conclusion": null}]'
for v in 2 000000002; do
  start=$SECONDS
  STATUS=0
  (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT="$v" bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
  took=$((SECONDS - start))
  [ "$STATUS" = 2 ] || fail "with FACTORY_CI_WAIT=$v, expected exit status 2, got $STATUS"
  [ "$took" -ge 1 ] && [ "$took" -le 15 ] || fail "with FACTORY_CI_WAIT=$v, ci-wait.sh waited ${took}s, not 2"
done

runs_at 1 '[{"name": "check", "status": "queued", "conclusion": null}]'
runs_at 3 '[{"name": "check", "status": "completed", "conclusion": "success"}]'
: > "$FX116/polls"
STATUS=0
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=999999999 bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
[ "$STATUS" = 0 ] || fail "with FACTORY_CI_WAIT=999999999, expected exit status 0, got $STATUS"
[ "$(polls)" = 3 ] || fail "with FACTORY_CI_WAIT=999999999, expected 3 polls, got $(polls)"

for pair in 7:7 000000007:7 999999999:999999999 0:1 000000000:1 010:10; do
  v="${pair%%:*}"; want="${pair#*:}"
  : > "$FX116/polls"
  fake_sleep
  STATUS=0
  (cd "$WORK" && PATH="$FX/158-sleep:$PATH" FACTORY_CI_POLL="$v" FACTORY_CI_WAIT=120 bash "$CIWAIT" 9) > "$OUT" 2>&1 \
    || STATUS=$?
  [ "$STATUS" = 0 ] || fail "with FACTORY_CI_POLL=$v, expected exit status 0, got $STATUS"
  [ "$(sleeps | sort -u)" = "$want" ] \
    || fail "with FACTORY_CI_POLL=$v, expected ci-wait.sh to ask sleep for $want seconds, got: $(sleeps)"
done
exit 0
