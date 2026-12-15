# shellcheck shell=bash
# For #429's tests: the gate flags each line of a PR body that starts with "factory-choice:", in a milestone. One
# fixture, from 30-lib.sh: the trunk main with AUTO_MERGE=off (named off) and with AUTO_MERGE=on (named on), each with
# the locked test and the implementation of issue 5 on top. Each case restores it and runs the gate on PR 9. Issue 5
# is risk:low, so the PR's body is the only source of a flag.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/30-lib.sh"

# ch_fixture: build and save the fixture.
ch_fixture() {
  gc_repo off
  gc_at start; gc_name off; gc_lock off
  gc_at start; gc_set AUTO_MERGE on; gc_name on; gc_lock on
  gc_save
}

# ch_pr <base> <body>: PR 9 for issue 5, risk:low, with a pass verdict, into <base>: milestone-2, with AUTO_MERGE=off
# on the trunk, or main, with AUTO_MERGE=on. The PR's body is the JSON value <body>, such as null or a string that
# jq made.
ch_pr() {
  if [ "$1" = main ]; then gc_pr on on-lock on-impl; else gc_pr off off-lock off-impl milestone-2; fi
  fx_state --argjson b "$2" '.pulls["9"].body = $b'
}

# ch_body <text>: <text> as a JSON string.
ch_body() { jq -n --arg b "$1" '$b'; }

# ch_merged: PR 9 is already merged, as the gate finds it on a second run.
ch_merged() { fx_state '.pulls["9"].merged = true | .pulls["9"].state = "closed"'; }

# ch_flags: the lines that the gate gave under "flags for the milestone review:", without the "- " before each.
ch_flags() { sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- ' | sed 's/^- //'; }

# ch_choice_flags: the flags that ch_flags gives and that start with "factory-choice:", in their order.
ch_choice_flags() { ch_flags | grep -E '^factory-choice:'; }

# ch_comment_flags: the flags of the factory-flags: comment on PR 9: its text after "factory-flags: ", split at each
# "; ", one a line. A last empty flag, from the "; " at the end of the comment, doesn't count.
ch_comment_flags() {
  local c
  c="$(jq -r '(.comments["9"] // [])[] | .body | select(startswith("factory-flags:"))' "$FAKE_GH_STATE")"
  [ "$(grep -c '^factory-flags:' <<<"$c")" = 1 ] || fail "expected one factory-flags: comment, got: $c"
  c="${c#factory-flags: }"
  python3 -c 'import sys
parts = sys.argv[1].split("; ")
if parts and parts[-1] in ("", ";"): parts.pop()
print("\n".join(parts))' "$c"
}

# ch_expect <case> <list> <flag>...: the flags of <list>, a command that prints them one a line, are these, in this
# order.
ch_expect() {
  local name="$1" list="$2" got want
  shift 2
  got="$($list)"
  want="$(printf '%s\n' "$@")"
  [ "$got" = "$want" ] || fail "case $name: expected the flags from $list:
$want
got:
$got"
}
