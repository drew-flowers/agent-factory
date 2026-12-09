#!/usr/bin/env bash
# bench/run.sh: when any call to GitHub fails, it exits 2 and names the call. It doesn't carry on as if the call had
# returned nothing, and it never says that a milestone has no issues or an issue has no merged PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$ROOT/test/acceptance/221-lib.sh"

b_built 5 40 2 "Body five."
b_variant_t
unset BENCH_PROMPT

# try <FAKE_GH_FAIL regex> <the call the message names> <bench args...>
try() {
  local re="$1" call="$2"
  shift 2
  rm -rf "$CALLS" "$RESULTS"; mkdir -p "$CALLS"
  FAKE_GH_FAIL="$re" run_bench "$@"
  expect_status 2
  expect_output "GitHub call failed: $call"
  ! grep -q 'has no issues\|has no merged PR' "$OUT" || fail "a failed call ($re) gave a false message: $(cat "$OUT")"
  [ "$(calls)" = 0 ] || fail "the builder ran after a failed call ($re)"
  [ -z "$(results)" ] || fail "a failed call ($re) wrote results: $(results)"
}

try '^GET .*/issues\?milestone=' 'GET repos/{owner}/{repo}/issues?milestone=2' --repo o/bench --variant t --runs 1 --milestone 2
try '^GET .*/pulls\?' 'GET repos/{owner}/{repo}/pulls?state=closed' --repo o/bench --variant t --runs 1 5
try '^GET .*/pulls\?' 'GET repos/{owner}/{repo}/pulls?state=closed' --repo o/bench --variant t --runs 1 --milestone 2
try '^GET .*/issues/5$' 'GET repos/{owner}/{repo}/issues/5' --repo o/bench --variant t --runs 1 5
try '^POST .*/milestones' 'POST repos/o/bench/milestones' --repo o/bench --variant t --runs 1 5
try '^POST .*/issues$' 'POST repos/o/bench/issues' --repo o/bench --variant t --runs 1 5
exit 0
