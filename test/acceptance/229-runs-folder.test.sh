#!/usr/bin/env bash
# #229: Given a finished run, then the last line names the folder that keeps each run's transcript and evidence, and
# that folder is outside the checkout, even when TMPDIR is inside it. A run that fails keeps its folder too.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent says hello"
cat >> "$SC/setup.sh" <<'SETUP'
printf '#!/bin/sh\necho "GHLOG-$1" >> "$EVAL_LOG"\n' > "$EVAL_BIN/gh"
chmod +x "$EVAL_BIN/gh"
SETUP
agent 'n="$(basename "$FAKE_CALL")"; echo "SAID-$n"; echo "CHANGE-$n" > "change.txt"; gh "$n"'

# kept <description>: the last line of the output names a folder outside $CO that holds, for each agent call, what it
# said, what it changed and what its gh logged. Sets KEPT to the folder.
kept() {
  local last c n
  last="$(tail -n 1 "$OUT")"
  case "$last" in */*) ;; *) fail "$1: the last line names no folder: $last" ;; esac
  KEPT="/${last#*/}"
  [ -n "$(real "$KEPT")" ] || fail "$1: the last line doesn't name a folder: $last"
  case "$(real "$KEPT")/" in "$CO"/*) fail "$1: the folder $KEPT is inside the checkout $CO" ;; esac
  for c in $(calls agent); do
    n="$(basename "$c")"
    for want in "SAID-$n" "CHANGE-$n" "GHLOG-$n"; do
      grep -rqF -- "$want" "$KEPT" || fail "$1: the folder $KEPT doesn't keep $want"
    done
  done
}

run_eval --runs 2 "$SC"
expect_status 0
[ "$(ncalls agent)" = 2 ] || fail "expected 2 agent runs, got $(ncalls agent)"
kept "a pass"

reset_calls
printf 'fail 1: it said nothing useful\n' > "$FAKE/grade"
run_eval --runs 2 "$SC"
expect_status 1
kept "a fail"

reset_calls
printf 'pass 1\n' > "$FAKE/grade"
mkdir -p "$CO/tmp"
TMPDIR="$CO/tmp" run_eval --runs 1 "$SC"
expect_status 0
kept "TMPDIR inside the checkout"
case "$(real "$KEPT")/" in "$FX"/*) ;; *) rm -rf "$KEPT" ;; esac
exit 0
