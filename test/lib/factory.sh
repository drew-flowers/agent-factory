# Shared helpers for tests of the factory's scripts. Source this from a *.test.sh file.
#
# Each test gets a temporary folder ($FX) holding a bare repo that plays GitHub's copy ($ORIGIN),
# a clone to work in ($WORK), and the state of a fake gh that answers only REST calls (test/lib/bin/gh).
# shellcheck shell=bash
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GATE="$ROOT/skills/work-issue/tools/merge-gate.sh"
FX="$(mktemp -d)"
trap 'rm -rf "$FX"' EXIT
ORIGIN="$FX/origin.git"
WORK="$FX/work"
OUT="$FX/out"
STATUS=""
export FAKE_GH_STATE="$FX/gh-state.json" FAKE_GH_LOG="$FX/gh-log.jsonl" FAKE_GH_ORIGIN="$ORIGIN"
export PATH="$ROOT/test/lib/bin:$PATH"
# Keep the user's git settings and identity out of the tests.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com

fail() {
  echo "FAIL: $*" >&2
  if [ -s "$OUT" ]; then echo "--- output of the last run:" >&2; cat "$OUT" >&2; fi
  exit 1
}

g() { git -C "$WORK" "$@" >/dev/null 2>&1 || fail "git $*"; }

# fx_repo [default-branch] [AUTO_MERGE]
# A repo whose default branch holds the factory's config from setup.sh's template and a check that passes.
fx_repo() {
  local default="${1:-main}" auto="${2:-off}"
  git init -q --bare -b "$default" "$ORIGIN" || fail "git init"
  git clone -q "$ORIGIN" "$WORK" 2>/dev/null || fail "git clone"
  g switch -q -c "$default"
  mkdir -p "$WORK/.factory"
  sed "s/^AUTO_MERGE=.*/AUTO_MERGE=$auto/" "$ROOT/skills/shape/templates/config" > "$WORK/.factory/config"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/.factory/check.sh"
  echo "a product" > "$WORK/README.md"
  g add -A
  g commit -q -m "Start"
  g push -q -u origin "$default"
  echo '{"pulls": {}, "issues": {}, "comments": {}}' > "$FAKE_GH_STATE"
}

# fx_branch <name> [from]: create a branch on origin.
fx_branch() {
  g fetch -q origin
  g push -q origin "origin/${2:-main}:refs/heads/$1"
}

# fx_state <jq filter>: change the fake gh's state.
fx_state() {
  local tmp="$FX/state.tmp"
  jq "$@" "$FAKE_GH_STATE" > "$tmp" || fail "jq $*"
  mv "$tmp" "$FAKE_GH_STATE"
}

# fx_pr <issue> <pr> [base]
# A ready PR: branch issue-<issue>-change from base, locked acceptance tests, then an implementation.
# Issue <issue> is risk:low with no milestone, and the PR has a pass verdict for its head commit.
# Sets BRANCH and HEAD_SHA.
fx_pr() {
  local n="$1" pr="$2" base="${3:-main}"
  BRANCH="issue-$n-change"
  g fetch -q origin
  g switch -q -c "$BRANCH" "origin/$base"
  mkdir -p "$WORK/test/acceptance"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/$n.test.sh"
  g add -A
  g commit -q -m "Add acceptance tests for #$n"
  g tag "acceptance/$n"
  echo "change for #$n" > "$WORK/change-$n.txt"
  g add -A
  g commit -q -m "Implement #$n"
  g push -q -u origin "$BRANCH" "refs/tags/acceptance/$n"
  HEAD_SHA="$(git -C "$WORK" rev-parse HEAD)"
  git -C "$ORIGIN" update-ref "refs/pull/$pr/head" "$HEAD_SHA" || fail "update-ref"
  g switch -q --detach "origin/$base"
  fx_state --arg n "$n" --arg pr "$pr" --arg base "$base" --arg br "$BRANCH" --arg sha "$HEAD_SHA" '
    .pulls[$pr] = {number: ($pr|tonumber), state: "open", draft: false, merged: false,
                   body: "Closes #\($n)", head: {ref: $br, sha: $sha}, base: {ref: $base}}
    | .issues[$n] = {number: ($n|tonumber), state: "open", state_reason: null,
                     labels: [{name: "risk:low"}, {name: "factory:review"}], milestone: null}
    | .comments[$pr] = [{id: 1, body: "factory-verdict: pass \($sha)"}]'
}

# fx_gate <pr> [args...]: run the gate in the clone. Sets STATUS; the output is in $OUT.
fx_gate() {
  STATUS=0
  (cd "$WORK" && bash "$GATE" "$@") > "$OUT" 2>&1 || STATUS=$?
}

expect_status() { [ "$STATUS" = "$1" ] || fail "expected exit status $1, got $STATUS"; }
expect_line() { grep -qxF -- "$1" "$OUT" || fail "no output line: $1"; }
expect_output() { grep -qF -- "$1" "$OUT" || fail "output doesn't contain: $1"; }
# state_is <jq expression that must be true>
state_is() { jq -e "$1" "$FAKE_GH_STATE" >/dev/null || fail "fake GitHub state isn't: $1"; }
