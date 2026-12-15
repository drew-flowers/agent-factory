# shellcheck shell=bash
# For the #430 tests of pick-batch.sh. Source it after test/lib/factory.sh.
# The milestone is 13. The owner has admin on the repo, and the builder has write.
# - "A waiting issue" has factory:needs-human and an escalation with no decision after it.
# - "A decided issue" has factory:needs-human, and an escalation with a decision of the owner after it.
# pick-batch.sh runs in $WORK, whose .factory/config has PARALLEL=2. FACTORY_PARALLEL is unset unless a case sets it.

# shellcheck disable=SC2034 # The tests that source this read PICK.
PICK="$ROOT/skills/run-milestone/tools/pick-batch.sh"
unset FACTORY_PARALLEL

# pb_repo: the folder to run in, and a fake GitHub with no issues, no comments and no PRs. Each case starts from it
# again with pb_reset.
pb_repo() {
  mkdir -p "$WORK/.factory"
  printf 'PARALLEL=2\n' > "$WORK/.factory/config"
  echo '{"pulls": {}, "issues": {}, "comments": {}, "permissions": {"owner": "admin", "builder": "write"}}' \
    > "$FX/empty-state.json"
  pb_reset
}

# pb_reset: the fake GitHub of pb_repo again.
pb_reset() {
  cp "$FX/empty-state.json" "$FAKE_GH_STATE"
  : > "$FAKE_GH_LOG"
}

# pb_issue <n> <labels> [depends] [touches] [milestone] [state]: issue <n>. <labels> is a comma-separated list of
# label names. [depends] is the text of its "## Depends on" section, "none" by default. [touches] is a
# space-separated list of entries, each written in backticks in its "## Touches" section; "-" gives the body no
# "## Touches" section, and the default is one entry, `file-<n>.md`, that overlaps no other issue's. [milestone] is
# 13 by default, and [state] is open by default.
pb_issue() {
  local n="$1" labels="$2" deps="${3:-none}" touches="${4:-file-$1.md}" ms="${5:-13}" state="${6:-open}" body t
  local entries=()
  body="## Goal
Issue $n.

## Depends on
$deps
"
  if [ "$touches" != - ]; then
    body="$body
## Touches
"
    read -r -a entries <<<"$touches"
    for t in "${entries[@]}"; do body="$body\`$t\`, "; done
    body="${body%, }
"
  fi
  body="$body
## Risk
- none
"
  fx_state --arg n "$n" --arg l "$labels" --arg b "$body" --arg ms "$ms" --arg st "$state" '
    .issues[$n] = {number: ($n | tonumber), title: "Issue \($n)", body: $b, state: $st, state_reason: null,
                   labels: [$l | split(",")[] | select(. != "") | {name: .}],
                   milestone: {number: ($ms | tonumber), title: "Milestone \($ms)"}}
    | .comments[$n] //= []'
}

# pb_comment <n> <login> <body>: a new comment on issue <n> by <login>, after every comment it has. Its id is higher
# than the id of every comment before it.
pb_comment() {
  fx_state --arg n "$1" --arg u "$2" --arg b "$3" '
    ([.comments[] | length] | add // 0) as $k
    | .comments[$n] = ((.comments[$n] // []) + [{id: (5000 + $k), body: $b, user: {login: $u},
                                                html_url: "https://example.com/issue/\($n)#c\(5000 + $k)"}])'
}

# pb_wait <n> [labels] [depends]: issue <n> waits for the owner: it has factory:needs-human and [labels], the
# "## Depends on" section [depends], and the builder's escalation.
pb_wait() {
  pb_issue "$1" "factory:needs-human${2:+,$2}" "${3:-none}"
  pb_comment "$1" builder "factory-escalation: Which way does issue $1 go?"
}

# pb_decided <n> [labels] [depends]: issue <n> has a decision: pb_wait, then the owner's decision after the escalation.
pb_decided() {
  pb_wait "$1" "${2:-}" "${3:-none}"
  pb_comment "$1" owner "factory-decision: Issue $1 goes the first way."
}

# pb_escalation <n>: the id of the newest comment on issue <n> that starts with "factory-escalation:".
pb_escalation() {
  jq -r --arg n "$1" '[.comments[$n][] | select(.body | startswith("factory-escalation:")) | .id] | last' \
    "$FAKE_GH_STATE"
}

# pb_pr <pr> <head> <base> open|closed|merged: PR <pr> from branch <head> into <base>.
pb_pr() {
  fx_state --arg pr "$1" --arg h "$2" --arg b "$3" --arg s "$4" '
    .pulls[$pr] = {number: ($pr | tonumber), state: (if $s == "open" then "open" else "closed" end),
                   draft: false, merged: ($s == "merged"),
                   merged_at: (if $s == "merged" then "2026-01-01T00:00:00Z" else null end),
                   body: "", head: {ref: $h, sha: "0000000000000000000000000000000000000000"}, base: {ref: $b}}'
}

# run_pick [args...]: run pick-batch.sh in $WORK. Sets STATUS. Standard output goes to $OUT.stdout, standard error to
# $OUT.stderr, and both to $OUT.
run_pick() {
  STATUS=0
  (cd "$WORK" && bash "$PICK" "$@") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_print <line>: standard output has exactly this line.
expect_print() { grep -qxF -- "$1" "$OUT.stdout" || fail "pick-batch.sh printed no line: $1"; }

# expect_no_batch <n>: no line of standard output starts with "batch <n>".
expect_no_batch() {
  ! grep -qE "^batch $1( |\$)" "$OUT.stdout" || fail "pick-batch.sh put issue $1 in the batch: $(cat "$OUT.stdout")"
}

# expect_skip <n>: standard output has a line "skip <n> <reason>", with a reason.
expect_skip() {
  grep -qE "^skip $1 [^ ]" "$OUT.stdout" || fail "pick-batch.sh printed no line 'skip $1 <reason>'"
}

# expect_lines <n>: standard output has exactly <n> lines.
expect_lines() {
  local got
  got="$(grep -c '' "$OUT.stdout")"
  [ "$got" = "$1" ] || fail "expected $1 lines of standard output, got $got"
}

# expect_issue_lines <n> <count>: exactly <count> lines of standard output are about issue <n>: their second word is
# <n>.
expect_issue_lines() {
  local got
  got="$(awk -v n="$1" '$2 == n' "$OUT.stdout" | grep -c '')"
  [ "$got" = "$2" ] || fail "expected $2 lines about issue $1, got $got"
}
