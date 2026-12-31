# shellcheck shell=bash
# For the #719 tests: the gate takes each unrequested rule of the verdict comment to the owner. Issue 5 is in
# milestone 7, and PR 9 comes from issue-5-change into milestone-7. PR 20 is the milestone PR, from milestone-7 into
# main, and it is open only where a test opens it. Source test/lib/factory.sh first.

# Two rule lines of a verdict comment, the first with a ";" in its words, and the flag that each one gives.
export RULE_ONE='factory-unrequested-rule: skills/a/SKILL.md:12: "Ask first; then act": the agent asks before it acts'
export RULE_TWO='factory-unrequested-rule: docs/specs/b.md:3: "at most 5 files": the builder stops at 5 files'
export FLAG_ONE='unrequested rule: skills/a/SKILL.md:12: "Ask first, then act": the agent asks before it acts'
export FLAG_TWO='unrequested rule: docs/specs/b.md:3: "at most 5 files": the builder stops at 5 files'

# ur_repo: the fixture, saved as ready: AUTO_MERGE=off, branch milestone-7, and PR 9, which the gate merges with no
# flag. Sets HEAD_SHA and BRANCH.
ur_repo() {
  fx_repo main off
  fx_branch milestone-7
  fx_pr 5 9 milestone-7
  fx_state '.issues["5"].milestone = {number: 7, title: "Seven"}'
  fx_save ready
}

# ur_verdict <line>...: PR 9's one comment is a pass verdict for its head, followed by these lines.
ur_verdict() {
  local body line
  body="factory-verdict: pass $HEAD_SHA acceptance/5"
  for line in "$@"; do body+=$'\n'"$line"; done
  fx_verdicts 9 "$body"
}

# ur_milestone_pr: PR 20 is open, from milestone-7 into main.
ur_milestone_pr() {
  fx_state '.pulls["20"] = {number: 20, state: "open", draft: false, merged: false, body: "Milestone",
                            head: {ref: "milestone-7", sha: "0"}, base: {ref: "main"}}'
}

# ur_count <pr>: how many comments the PR has.
ur_count() { jq --arg n "$1" '(.comments[$n] // []) | length' "$FAKE_GH_STATE"; }

# ur_flags_comment: the bodies of PR 9's factory-flags: comments.
ur_flags_comment() {
  jq -r '(.comments["9"] // [])[] | .body | select(startswith("factory-flags:"))' "$FAKE_GH_STATE"
}

# ur_expect_flags <flag>...: PR 9 has one factory-flags: comment, with these flags in this order, and issue 5 has
# factory:flagged.
ur_expect_flags() {
  local want got
  want="factory-flags: $(printf '%s; ' "$@")"
  got="$(ur_flags_comment)"
  [ "$got" = "$want" ] || fail "expected the comment '$want', got: '$got'"
  state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'
}

# ur_expect_merged: the gate merged PR 9.
ur_expect_merged() {
  expect_status 0
  expect_line "GATE: MERGED into milestone-7"
  state_is '.pulls["9"].merged == true'
}

# ur_expect_milestone_comment: PR 20 has one comment, which starts with "factory-unrequested-rules: PR #9" and has
# one line for RULE_ONE and one for RULE_TWO.
ur_expect_milestone_comment() {
  local body rest
  [ "$(ur_count 20)" = 1 ] || fail "expected one comment on PR 20, got $(ur_count 20)"
  body="$(jq -r '.comments["20"][0].body' "$FAKE_GH_STATE")"
  [ "$(head -n 1 <<<"$body")" = "factory-unrequested-rules: PR #9" ] || fail "wrong first line: $body"
  rest="$(tail -n +2 <<<"$body" | grep .)"
  [ "$(grep -c . <<<"$rest")" = 2 ] || fail "expected one line for each rule line, got: $body"
  grep -F 'skills/a/SKILL.md:12' <<<"$rest" | grep -qF 'the agent asks before it acts' || fail "no line for rule one: $body"
  grep -F 'docs/specs/b.md:3' <<<"$rest" | grep -qF 'the builder stops at 5 files' || fail "no line for rule two: $body"
}
