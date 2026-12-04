#!/usr/bin/env bash
# #25. Since #94, the label is factory:needs-refinement, which replaced factory:draft.
# Given an open draft issue, when the command in /shape step 5 that closes the draft runs, then the
# issue's state is closed.
# The command is the gh command in step 5 that sets state=closed. Its <placeholder> is filled by the draft's
# number. Another open draft stays open.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
skill="$ROOT/skills/shape/SKILL.md"
cmd="$(skill_step_code "$skill" 5 | grep -E '^gh ' | grep -F 'state=closed' | head -1)"
[ -n "$cmd" ] || fail "step 5 of /shape has no gh command that closes the draft"
fx_state '.issues = {
  "4": {"number": 4, "title": "Design: this design", "body": "x", "state": "open",
        "labels": [{"name": "factory:needs-refinement"}], "milestone": null},
  "6": {"number": 6, "title": "Design: another design", "body": "x", "state": "open",
        "labels": [{"name": "factory:needs-refinement"}], "milestone": null}}'
STATUS=0
(cd "$WORK" && bash -c "$(sed -E 's/<[a-z][a-z -]*>/4/g' <<<"$cmd")") > "$OUT" 2>&1 || STATUS=$?
[ "$STATUS" = 0 ] || fail "the command exits $STATUS: $(cat "$OUT")"
state_is '.issues["4"].state == "closed"'
state_is '.issues["6"].state == "open"'
