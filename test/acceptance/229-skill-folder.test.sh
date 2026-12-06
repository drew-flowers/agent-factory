#!/usr/bin/env bash
# #229: Given a skill's folder in place of a scenario's, then eval.sh runs each scenario in it.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark first "the agent says hello"
scenario evalmark second "the agent says hello"
echo "notes on these evals" > "$EVALS/evalmark/README.md"
run_eval --runs 2 "$EVALS/evalmark"
expect_status 0
grep -qx 'eval: pass evalmark/first 2/2' "$OUT" || fail "no line 'eval: pass evalmark/first 2/2'"
grep -qx 'eval: pass evalmark/second 2/2' "$OUT" || fail "no line 'eval: pass evalmark/second 2/2'"
[ "$(ncalls agent)" = 4 ] || fail "expected 4 agent runs, 2 for each scenario, got $(ncalls agent)"
[ "$(for c in $(calls agent); do input "$c"; done | grep -c PROMPT-first)" = 2 ] \
  || fail "the scenario 'first' didn't get 2 runs"
[ "$(for c in $(calls agent); do input "$c"; done | grep -c PROMPT-second)" = 2 ] \
  || fail "the scenario 'second' didn't get 2 runs"
exit 0
