#!/usr/bin/env bash
# #229: Given --runs 5, then each scenario runs 5 times. Given no --runs, it runs 3 times. A --runs that isn't a
# whole number above 0 is an error: eval.sh exits 2 and runs nothing.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent says hello"
run_eval --runs 5 "$SC"
expect_status 0
[ "$(ncalls agent)" = 5 ] || fail "--runs 5: expected 5 agent runs, got $(ncalls agent)"
[ "$(ncalls grader)" = 5 ] || fail "--runs 5: expected 5 grader calls, got $(ncalls grader)"
grep -qx 'eval: pass evalmark/s1 5/5' "$OUT" || fail "--runs 5: no line 'eval: pass evalmark/s1 5/5'"

reset_calls
run_eval "$SC"
expect_status 0
[ "$(ncalls agent)" = 3 ] || fail "no --runs: expected 3 agent runs, got $(ncalls agent)"
[ "$(ncalls grader)" = 3 ] || fail "no --runs: expected 3 grader calls, got $(ncalls grader)"
grep -qx 'eval: pass evalmark/s1 3/3' "$OUT" || fail "no --runs: no line 'eval: pass evalmark/s1 3/3'"

for n in 0 -1 abc '' 2.5 ' 2' '2 ' 1e1 99999999999999999999; do
  reset_calls
  run_eval --runs "$n" "$SC"
  [ "$STATUS" = 2 ] || fail "--runs '$n' gave exit $STATUS, not 2"
  [ "$(ncalls agent)" = 0 ] || fail "--runs '$n' ran the agent"
done
reset_calls
run_eval "$SC" --runs
[ "$STATUS" = 2 ] || fail "--runs with no number gave exit $STATUS, not 2"
[ "$(ncalls agent)" = 0 ] || fail "--runs with no number ran the agent"
exit 0
