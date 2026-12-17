# shellcheck shell=bash
# For the #515 tests of builder-model.sh. Source it after test/lib/factory.sh.
# The issue under test is 5, in milestone 13. builder-model.sh runs in $WORK. FACTORY_BUILDER_MODEL is unset unless a
# case sets it.

# shellcheck disable=SC2034 # The tests that source this read MODEL.
MODEL="$ROOT/skills/run-milestone/tools/builder-model.sh"
unset FACTORY_BUILDER_MODEL

# bm_reset: the folder to run in, and a fake GitHub with no issue, no comment and no PR.
bm_reset() {
  mkdir -p "$WORK"
  echo '{"pulls": {}, "issues": {}, "comments": {}}' > "$FAKE_GH_STATE"
  : > "$FAKE_GH_LOG"
}

# bm_issue <n> [labels]: open issue <n> in milestone 13. [labels] is a comma-separated list of label names.
bm_issue() {
  fx_state --arg n "$1" --arg l "${2:-}" '
    .issues[$n] = {number: ($n | tonumber), title: "Issue \($n)", body: "## Goal\nIssue \($n).\n", state: "open",
                   state_reason: null, labels: [$l | split(",")[] | select(. != "") | {name: .}],
                   milestone: {number: 13, title: "Milestone 13"}}
    | .comments[$n] //= []'
}

# bm_comment <n> <body>: a new comment on issue <n>, after each comment it has.
bm_comment() {
  fx_state --arg n "$1" --arg b "$2" '
    ([.comments[] | length] | add // 0) as $k
    | .comments[$n] = ((.comments[$n] // []) + [{id: (5000 + $k), body: $b, user: {login: "builder"}}])'
}

# bm_pr <pr> <head> open|closed|merged: PR <pr> from branch <head> into milestone-13.
bm_pr() {
  fx_state --arg pr "$1" --arg h "$2" --arg s "$3" '
    .pulls[$pr] = {number: ($pr | tonumber), state: (if $s == "open" then "open" else "closed" end),
                   draft: false, merged: ($s == "merged"),
                   merged_at: (if $s == "merged" then "2026-01-01T00:00:00Z" else null end),
                   body: "", head: {ref: $h, sha: "0000000000000000000000000000000000000000"},
                   base: {ref: "milestone-13"}}'
}

# run_model [args...]: run builder-model.sh in $WORK. Sets STATUS. Standard output goes to $OUT.stdout, standard error
# to $OUT.stderr, and both to $OUT.
run_model() {
  STATUS=0
  (cd "$WORK" && bash "$MODEL" "$@") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_model <model>: it exited 0, and its standard output is exactly one line, <model>.
expect_model() {
  expect_status 0
  [ "$(grep -c '' "$OUT.stdout")" = 1 ] || fail "expected one line of standard output, got: $(cat "$OUT.stdout")"
  [ "$(cat "$OUT.stdout")" = "$1" ] || fail "expected the model '$1', got '$(cat "$OUT.stdout")'"
}
