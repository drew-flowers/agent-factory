#!/usr/bin/env bash
# #229: Given a setup.sh that exits non-zero, then eval.sh exits 2 and names the scenario. The agent doesn't start.
source "$(dirname "$0")/229-lib.sh"

for code in 1 7 127; do
  scenario evalmark "broken-$code" "the agent says hello"
  printf 'echo half a fixture > a.txt\nexit %s\n' "$code" > "$SC/setup.sh"
  reset_calls
  run_eval --runs 2 "$SC"
  [ "$STATUS" = 2 ] || fail "a setup.sh that exits $code gave exit $STATUS, not 2"
  grep -q "evalmark/broken-$code" "$OUT" || fail "a setup.sh that exits $code: the output doesn't name the scenario"
  [ "$(ncalls agent)" = 0 ] || fail "the agent started after setup.sh exited $code"
done
exit 0
