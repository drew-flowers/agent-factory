#!/usr/bin/env bash
# #229: Given each run, then the grader's call gets the rubric, the transcript, the fixture's changes and the
# EVAL_LOG file, and not the skill's text. The grader runs in a session of its own.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "RUBRIC-ONE the agent edits notes" "RUBRIC-TWO the agent views issue 5"
cat > "$SC/setup.sh" <<'SETUP'
git init -q .
echo OLD-NOTE > notes.txt
echo GONE-CONTENT > gone.txt
git add -A && git -c user.name=t -c user.email=t@example.com commit -q -m start
printf '#!/bin/sh\necho "GHLOG-CALL $*" >> "$EVAL_LOG"\necho "{}"\n' > "$EVAL_BIN/gh"
chmod +x "$EVAL_BIN/gh"
SETUP
agent 'echo "AGENT-SAYS-$(basename "$FAKE_CALL")"
echo NEW-NOTE > notes.txt
echo ADDED-CONTENT > added.txt
rm gone.txt
gh issue view 5 > /dev/null'

run_eval --runs 2 "$SC"
expect_status 0
[ "$(ncalls grader)" = 2 ] || fail "expected 2 grader calls, one for each run, got $(ncalls grader)"
i=0
for g in $(calls grader); do
  i=$((i + 1))
  a="$(calls agent | sed -n "${i}p")"
  in="$(input "$g")"
  for want in RUBRIC-ONE RUBRIC-TWO "AGENT-SAYS-$(basename "$a")" NEW-NOTE OLD-NOTE ADDED-CONTENT gone.txt \
    "GHLOG-CALL issue view 5"; do
    printf '%s\n' "$in" | grep -qF -- "$want" || fail "grader call $i didn't get '$want'"
  done
  ! printf '%s\n' "$in" | grep -q SKILLTEXT-7f3a || fail "grader call $i got the skill's text"
  [ "$(cat "$g/mode")" = new ] || fail "grader call $i resumed or continued a session"
  for c in $(calls agent); do
    [ "$(cat "$g/session")" != "$(cat "$c/session")" ] || fail "grader call $i ran in the agent's session"
  done
done
exit 0
