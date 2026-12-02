#!/usr/bin/env bash
# #25: Given one open and one closed factory:draft issue, when the command in /shape step 1 for drafts runs,
# then it prints one line. The line contains the open issue's number and title.
# The command is the gh command in step 1 that names factory:draft. An open issue without the label, and an
# open issue whose label only starts with factory:draft, don't count as drafts.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
skill="$ROOT/skills/shape/SKILL.md"
cmd="$(skill_step_code "$skill" 1 | grep -E '^gh ' | grep -F 'factory:draft' | head -1)"
[ -n "$cmd" ] || fail "step 1 of /shape has no gh command that names factory:draft"
grep -qE '<[a-z][a-z -]*>' <<<"$cmd" && fail "the command has a placeholder: $cmd"
fx_state '.issues = {
  "7":  {"number": 7,  "title": "Draft: the lock moves to branches", "body": "x", "state": "open",
         "labels": [{"name": "factory:draft"}], "milestone": null},
  "8":  {"number": 8,  "title": "Draft: an old design", "body": "x", "state": "closed", "state_reason": "completed",
         "labels": [{"name": "factory:draft"}], "milestone": null},
  "9":  {"number": 9,  "title": "Not a draft", "body": "x", "state": "open",
         "labels": [{"name": "factory:ready"}], "milestone": null},
  "10": {"number": 10, "title": "Also not a draft", "body": "x", "state": "open",
         "labels": [{"name": "factory:draft-old"}], "milestone": null}}'
STATUS=0
(cd "$WORK" && bash -c "$cmd") > "$OUT" 2>&1 || STATUS=$?
[ "$STATUS" = 0 ] || fail "the command exits $STATUS: $(cat "$OUT")"
lines="$(grep -c . "$OUT")"
[ "$lines" = 1 ] || fail "expected one line, got $lines: $(cat "$OUT")"
grep -qE '(^|[^0-9])7([^0-9]|$)' "$OUT" || fail "the line doesn't contain the open draft's number 7: $(cat "$OUT")"
grep -qF 'Draft: the lock moves to branches' "$OUT" || fail "the line doesn't contain the open draft's title: $(cat "$OUT")"
