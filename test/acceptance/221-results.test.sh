#!/usr/bin/env bash
# #221: Given each run, then bench/run.sh adds one JSON line to bench/results.jsonl in this repo's clone, with these
# fields:
#   - the variant, the issue and the run
#   - gate: the last GATE: line of the run, or none
#   - the fail verdicts, the amendments and the escalations, counted as counts.sh counts them
#   - the product lines, counted as #220 counts them
#   - the tokens and the seconds, from the builder's JSON output
# The fields are named variant, issue, run, gate, fail_verdicts, amendments, escalations, product_lines, tokens and
# seconds. issue is the closed issue's number. The tokens are the sum of the four counts in the builder's usage, and
# the seconds its duration_ms over 1000. The run's facts are on the issue that the run created, and its PRs, in the
# throwaway repo: the fake builder makes them.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

b_built 5 40 null "Body five."
b_variant_t
unset BENCH_PROMPT
mkdir -p "$WORK/bench"
echo '{"variant":"old","issue":1,"run":1}' > "$RESULTS"

# The builder's work: a merged PR for the new issue N with 5 product lines, 3 fail verdict lines in two comments, one
# escalation, two amendment tags and a first lock tag on the throwaway repo.
cat > "$FX/builder-act" <<'EOF'
n="${1#/work-issue }"
pr=$((n + 500))
tmp="$FAKE_GH_STATE.act"
jq --arg n "$n" --arg pr "$pr" '
  .pulls[$pr] = {number: ($pr | tonumber), state: "closed", draft: false, merged: true, merged_at: "2026-01-02T03:04:05Z",
    body: "Closes #\($n)", head: {ref: "issue-\($n)-b", sha: "x"}, base: {ref: "main"},
    files: [{filename: "src/x.sh", status: "added", additions: 4, deletions: 1, changes: 5},
            {filename: "test/acceptance/x.test.sh", status: "added", additions: 50, deletions: 0, changes: 50}]}
  | .comments[$pr] = [{id: 1, body: "A finding.\nfactory-cause: code\nfactory-verdict: fail abc acceptance/\($n)\nfactory-verdict: fail abc acceptance/\($n)"},
                      {id: 2, body: "factory-verdict: fail def acceptance/\($n).1"},
                      {id: 3, body: "factory-verdict: pass def acceptance/\($n).2"}]
  | .comments[$n] = [{id: 4, body: "factory-escalation: stuck"}, {id: 5, body: "not an escalation"}]' \
  "$FAKE_GH_STATE" > "$tmp" && mv "$tmp" "$FAKE_GH_STATE"
for t in "acceptance/$n" "acceptance/$n.1" "acceptance/$n.2"; do git tag "$t" && git push -q origin "refs/tags/$t"; done
EOF

run_bench --repo o/bench --variant t --runs 2 5
expect_status 0
[ "$(results | wc -l | tr -d ' ')" = 3 ] || fail "bench/results.jsonl doesn't hold the old line and two new ones: $(results)"
[ "$(results | head -n 1)" = '{"variant":"old","issue":1,"run":1}' ] || fail "the old line changed: $(results | head -n 1)"
for r in 1 2; do
  line="$(results | sed -n "$((r + 1))p")"
  jq -e --argjson r "$r" '.variant == "t" and .issue == 5 and .run == $r
    and .gate == "GATE: MERGED into milestone-1"
    and .fail_verdicts == 3 and .amendments == 2 and .escalations == 1 and .product_lines == 5
    and .tokens == 1123 and .seconds == 61.5' <<<"$line" > /dev/null || fail "run $r's line is wrong: $line"
done

# A run with no GATE: line records gate none.
rm -f "$FX/builder-act"
printf '%s\n' '{"type":"result","result":"I stopped. LAND: REFUSED","duration_ms":2000,"usage":{"input_tokens":7,"output_tokens":1,"cache_creation_input_tokens":0,"cache_read_input_tokens":2}}' \
  > "$FX/builder-out"
run_bench --repo o/bench --variant t --runs 1 5
expect_status 0
line="$(results | tail -n 1)"
jq -e '.variant == "t" and .issue == 5 and .run == 1 and .gate == "none" and .fail_verdicts == 0 and .amendments == 0
  and .escalations == 0 and .product_lines == 0 and .tokens == 10 and .seconds == 2' <<<"$line" > /dev/null \
  || fail "the line of a run with no GATE: line is wrong: $line"
exit 0
