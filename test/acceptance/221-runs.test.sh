#!/usr/bin/env bash
# #221: Given no --runs, then bench/run.sh runs each 3 times. With --runs <N>, it runs each issue N times.
# A --runs value with leading zeros is the same number. Each run creates the issue again.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

b_built 5 40 null "Body five."
b_built 3 41 null "Body three."
b_variant_t
unset BENCH_PROMPT

# new_issues: how many issues were created in o/bench.
new_issues() {
  jq -s '[.[] | select(.method == "POST" and (.path | test("^/?repos/o/bench/issues/?$")))] | length' "$FAKE_GH_LOG"
}

run_bench --repo o/bench --variant t 5 3
expect_status 0
[ "$(calls)" = 6 ] || fail "with no --runs, the builder ran $(calls) times, not 6 for 2 issues"
[ "$(new_issues)" = 6 ] || fail "with no --runs, $(new_issues) issues were created, not 6"
[ "$(results | jq -r '"\(.issue) \(.run)"' | tr '\n' ',')" = "5 1,5 2,5 3,3 1,3 2,3 3," ] \
  || fail "with no --runs, the results are $(results | jq -c '[.issue, .run]' | tr '\n' ' ')"

rm -rf "$CALLS" "$RESULTS"; mkdir -p "$CALLS"; : > "$FAKE_GH_LOG"
run_bench --repo o/bench --variant t --runs 2 5
expect_status 0
[ "$(calls)" = 2 ] || fail "with --runs 2, the builder ran $(calls) times, not 2"
[ "$(results | jq -r '"\(.issue) \(.run)"' | tr '\n' ',')" = "5 1,5 2," ] \
  || fail "with --runs 2, the results are $(results | jq -c '[.issue, .run]' | tr '\n' ' ')"

rm -rf "$CALLS" "$RESULTS"; mkdir -p "$CALLS"; : > "$FAKE_GH_LOG"
run_bench --repo o/bench --variant t --runs 01 5
expect_status 0
[ "$(calls)" = 1 ] || fail "with --runs 01, the builder ran $(calls) times, not 1"
exit 0
