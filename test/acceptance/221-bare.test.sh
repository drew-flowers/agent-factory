#!/usr/bin/env bash
# #221: bare is a second baseline, not a rule. Its env: line sets BENCH_PROMPT to the issue and the instruction to
# make .factory/check.sh pass and get a pass from verify-pr. bench/run.sh gives BENCH_PROMPT to the builder in place
# of /work-issue <N>.
# Here bench/run.sh runs this repo's bare variant on an issue, and the builder's prompt holds the issue's title and
# body, .factory/check.sh and verify-pr, and no /work-issue. The variant changes no file. A BENCH_PROMPT from the
# caller's environment, with no variant that sets one, replaces /work-issue <N> too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

body='Make the widget blue.
## Acceptance criteria
- [ ] Given a widget, then it is blue.'
b_built 5 40 null "$body"
cp "$ROOT/bench/variants/bare.variant" "$WORK/bench/variants/bare.variant"
unset BENCH_PROMPT

run_bench --repo o/bench --variant bare --runs 1 5
expect_status 0
[ "$(calls)" = 1 ] || fail "the builder ran $(calls) times, not once"
prompt="$(tail -n +1 "$CALLS/1/args")"
grep -qF 'Make the widget blue.' <<<"$prompt" || fail "the prompt hasn't the issue's body: $prompt"
grep -qF 'Given a widget, then it is blue.' <<<"$prompt" || fail "the prompt hasn't the issue's body: $prompt"
grep -qF '.factory/check.sh' <<<"$prompt" || fail "the prompt doesn't name .factory/check.sh: $prompt"
grep -qF 'verify-pr' <<<"$prompt" || fail "the prompt doesn't name verify-pr: $prompt"
! grep -qF '/work-issue' <<<"$prompt" || fail "the prompt names /work-issue: $prompt"
[ "$(call_file 1 rules)" = "$(printf 'rule one\nrule two\nrule end')" ] || fail "bare changed rules.txt"

rm -rf "$CALLS"; mkdir -p "$CALLS"
b_variant plain "rule: none
file: none
reason: no recorded reason
env:
"
BENCH_PROMPT='Just build it.' run_bench --repo o/bench --variant plain --runs 1 5
expect_status 0
[ "$(tail -n 1 "$CALLS/1/args")" = 'Just build it.' ] || fail "the prompt isn't BENCH_PROMPT: $(cat "$CALLS/1/args")"
exit 0
