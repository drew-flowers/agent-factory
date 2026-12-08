#!/usr/bin/env bash
# #221: Given --milestone <M> in place of the issues, then bench/run.sh runs each issue of milestone M, lowest number
# first. Here milestone 2 holds issues 9, 4 and 12, listed by GitHub newest first, and a PR. Issue 6 is in milestone
# 3, and issue 7 in none: neither runs.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

b_built 9 50 2 "Body nine."
b_built 4 51 2 "Body four."
b_built 12 52 2 "Body twelve."
b_built 6 53 3 "Body six."
b_built 7 54 null "Body seven."
# A PR in milestone 2, as GitHub lists PRs among the issues.
fx_state '.issues["55"] = {number: 55, title: "A PR", body: "Body PR.", state: "closed", labels: [],
  milestone: {number: 2, title: "Milestone 2"}, pull_request: {url: "x"}}'
b_variant_t
unset BENCH_PROMPT

run_bench --repo o/bench --variant t --runs 1 --milestone 2
expect_status 0
[ "$(calls)" = 3 ] || fail "the builder ran $(calls) times, not 3"
k=0
# Each issue, with the word in its body. No case statement in $( ): bash 3.2 can't parse its patterns there.
for issue in 4:four 9:nine 12:twelve; do
  n="${issue%%:*}"; word="${issue#*:}"
  k=$((k + 1))
  new="$(tail -n 1 "$CALLS/$k/args")"; new="${new#/work-issue }"
  body="$(jq -r --arg new "$new" '.[$new].body' "$CALLS/$k/issues.json")"
  [ "$body" = "Body $word." ] \
    || fail "run $k built '$body', not issue $n"
  [ "$(call_file $k parent)" = "$(cat "$FX/base-$n")" ] || fail "run $k didn't build on issue $n's base"
done
[ "$(results | jq -r .issue | tr '\n' ' ')" = "4 9 12 " ] \
  || fail "the results are for issues $(results | jq -r .issue | tr '\n' ' '), not 4 9 12"
exit 0
