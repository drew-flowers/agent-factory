# shellcheck shell=bash
# For the tests of ci-wait.sh: #84, and the #98, #116 and #158 tests that they absorb. Source it after
# test/lib/factory.sh.
# ci-wait.sh reads only the fake GitHub, so the fixture is the fake GitHub's state, with no repo: PR 9 for issue 5,
# open, whose head is HEAD_SHA on branch issue-5-change. EARLIER_SHA is the PR's earlier commit, and BASE_SHA is the
# commit of its base branch, main. The repo has no workflows and no check runs until a case gives them.
# "A poll" is one read of the head's check runs. A fake sleep, first on PATH for ci_wait, logs its arguments, one
# call a line, and returns at once. Before its <k>-th call returns, if runs_at gave runs for poll <k+1>, they become
# the head's check runs. So the runs change between polls, as they do while ci-wait.sh sleeps.

# shellcheck disable=SC2034 # The tests that source this read these.
CIWAIT="$ROOT/skills/work-issue/tools/ci-wait.sh"
HEAD_SHA=c0ffee0000000000000000000000000000000009
EARLIER_SHA=c0ffee0000000000000000000000000000000008
BASE_SHA=ba5e000000000000000000000000000000000001
CI="$FX/84"

# CI_JQ: jq definitions for ci_state. workflows(<states>): the repo's workflows, one for each state, such as
# "active". runs(<runs>): the head's check runs, each {"name", "status", "conclusion"} and maybe "details_url".
# runs_on(<sha>; <runs>): the check runs of another commit.
CI_JQ='def workflows($s): .workflows = ($s | to_entries | map({id: (.key + 1), name: "ci \(.key + 1)",
         path: ".github/workflows/ci\(.key + 1).yml", state: .value}));
       def runs($r): .check_runs[.pulls["9"].head.sha] = $r;
       def runs_on($sha; $r): .check_runs[$sha] = $r;'

# ci_fixture: the fake GitHub's state for every case, and the fake sleep.
ci_fixture() {
  mkdir -p "$CI/bin" || fail "mkdir $CI"
  jq -n --arg head "$HEAD_SHA" '{
    pulls: {"9": {number: 9, state: "open", draft: false, merged: false, body: "Closes #5",
                  head: {ref: "issue-5-change", sha: $head}, base: {ref: "main"}}},
    issues: {"5": {number: 5, title: "Issue 5", body: "", state: "open", labels: [], milestone: null}},
    comments: {}, labels: {}}' > "$CI/base.json" || fail "write the fake GitHub's state"
  cat > "$CI/bin/sleep" <<'SLEEP'
#!/usr/bin/env bash
d="${0%/bin/sleep}"
printf '%s\n' "$*" >> "$d/sleeps"
n=1
while read -r _; do n=$((n + 1)); done < "$d/sleeps"
if [ -f "$d/runs.$n" ]; then
  jq --slurpfile r "$d/runs.$n" '.check_runs[.pulls["9"].head.sha] = $r[0]' "$FAKE_GH_STATE" > "$FAKE_GH_STATE.84" \
    && mv "$FAKE_GH_STATE.84" "$FAKE_GH_STATE"
fi
exit 0
SLEEP
  chmod +x "$CI/bin/sleep" || fail "chmod the fake sleep"
}

# ci_state [<jq options>...] <edit>: start a case. The fake GitHub's state is the fixture's, changed by <edit>, a jq
# filter that can use the definitions in CI_JQ. The case has no runs_at runs, no sleeps and no calls to GitHub yet.
ci_state() {
  local f
  jq "${@:1:$#-1}" "$CI_JQ ${*: -1}" "$CI/base.json" > "$FAKE_GH_STATE" || fail "can't edit the state: ${*: -1}"
  for f in "$CI"/runs.*; do [ ! -e "$f" ] || rm -f "$f"; done
  : > "$CI/sleeps"
  : > "$FAKE_GH_LOG"
}

# runs_at <k> <json array>: from poll <k> on, the head's check runs are <json array>. <k> is 2 or more.
runs_at() { printf '%s\n' "$2" > "$CI/runs.$1"; }

# ci_wait [<name>=<value>...]: run ci-wait.sh 9 with these settings and the fake sleep. Sets STATUS; the output is
# in $OUT.
ci_wait() {
  STATUS=0
  ( for a in "$@"; do export "${a?}"; done
    PATH="$CI/bin:$PATH" exec bash "$CIWAIT" 9 ) > "$OUT" 2>&1 || STATUS=$?
}

# ci_wait_bg <case> <edit> [<name>=<value>...]: run ci-wait.sh 9 as ci_wait does, but in the background, with the
# real sleep, and on a copy of the fixture's state changed by <edit>, in $FX/bg-<case>. Other cases can run
# meanwhile. When it ends, $FX/bg-<case>/result holds its exit status and the seconds it took.
ci_wait_bg() {
  local d="$FX/bg-$1" edit="$2"
  shift 2
  mkdir -p "$d" || fail "mkdir $d"
  jq "$CI_JQ $edit" "$CI/base.json" > "$d/state.json" || fail "can't edit the state: $edit"
  ( export FAKE_GH_STATE="$d/state.json" FAKE_GH_LOG="$d/log"
    for a in "$@"; do export "${a?}"; done
    : > "$d/log"
    s=$SECONDS; st=0
    bash "$CIWAIT" 9 > "$d/out" 2>&1 || st=$?
    echo "$st $((SECONDS - s))" > "$d/result" ) &
}

# ci_bg_result <case>: after wait, set STATUS and TOOK to the background case's exit status and seconds, and OUT to
# its output.
ci_bg_result() {
  OUT="$FX/bg-$1/out"
  read -r STATUS TOOK < "$FX/bg-$1/result" || fail "case $1 left no result"
}

# polls [log]: how many polls ci-wait.sh made, from the fake GitHub's log of calls, $FAKE_GH_LOG by default.
polls() { grep -c 'check-runs' "${1:-$FAKE_GH_LOG}" || true; }

# sleeps: the arguments of each call to the fake sleep, one call a line.
sleeps() { cat "$CI/sleeps"; }

# expect_exit <status> <case>: ci-wait.sh exited <status>. <case> names the case in the failure.
expect_exit() { [ "$STATUS" = "$1" ] || fail "$2: expected exit status $1, got $STATUS"; }
