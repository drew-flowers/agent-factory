#!/usr/bin/env bash
# #201: Given counts.sh and the bans rule, then their behaviour doesn't change: their tests pass as before. Those are
# the tests of #172 and #174, which run bans.sh, and of #183, which run counts.sh.
source "$(dirname "$0")/../lib/factory.sh"
cd "$ROOT" || fail "cd $ROOT"
for n in 172 174 183; do
  found=0
  for t in test/acceptance/"$n"-*.test.sh; do
    [ -f "$t" ] || continue
    found=1
    bash "$t" < /dev/null > "$OUT" 2>&1 || fail "$t fails"
  done
  [ "$found" = 1 ] || fail "no tests of #$n"
done
: > "$OUT"
exit 0
