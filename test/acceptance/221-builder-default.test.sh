#!/usr/bin/env bash
# #221: BENCH_BUILDER defaults to claude -p --output-format json. Here BENCH_BUILDER is unset, and a fake claude on
# PATH records its arguments: the default's words, then the prompt.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

b_built 5 40 null "Body five."
b_variant_t
unset BENCH_PROMPT BENCH_BUILDER
mkdir -p "$FX/bin"
cp "$FX/builder" "$FX/bin/claude"
export PATH="$FX/bin:$PATH"

run_bench --repo o/bench --variant t --runs 1 5
expect_status 0
[ "$(calls)" = 1 ] || fail "claude ran $(calls) times, not once"
new="$(jq -r '[.[] | select(.state == "open" and .body == "Body five.")] | .[0].number' "$CALLS/1/issues.json")"
[ "$(cat "$CALLS/1/args")" = "-p
--output-format
json
/work-issue $new" ] || fail "claude's arguments are: $(cat "$CALLS/1/args")"
jq -e '.tokens == 1123' "$RESULTS" > /dev/null || fail "the results don't hold claude's tokens: $(results)"
exit 0
