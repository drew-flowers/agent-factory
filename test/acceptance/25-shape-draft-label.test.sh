#!/usr/bin/env bash
# #25: Given a repo with no factory:draft label, when the commands that create the draft run, then the repo
# has that label, and the new issue has it.
# The commands are the fenced code blocks in step 3 of /shape, run in order as one bash script each, with each
# <placeholder> filled by the word 1.
source "$(dirname "$0")/../lib/factory.sh"
skill="$ROOT/skills/shape/SKILL.md"
n="$(skill_step_blocks "$skill" 3 "$FX/blocks")"
[ "$n" -ge 1 ] 2>/dev/null || fail "step 3 of /shape has no code block"
fx_repo main on
fx_state '.issues = {} | .pulls = {} | .labels = {"factory:ready": {"name": "factory:ready", "color": "0E8A16", "description": "x"}}'
for i in $(seq 1 "$n"); do
  sed -E 's/<[a-z][a-z -]*>/1/g' "$FX/blocks/$i.sh" > "$FX/run-$i.sh"
  STATUS=0
  (cd "$WORK" && bash -e "$FX/run-$i.sh") > "$OUT" 2>&1 || STATUS=$?
  [ "$STATUS" = 0 ] || fail "block $i exits $STATUS: $(cat "$OUT")"
done
state_is '.labels["factory:draft"].name == "factory:draft"'
new="$(jq -r '.issues | keys[]' "$FAKE_GH_STATE" | head -1)"
[ -n "$new" ] || fail "the commands made no issue"
state_is ".issues[\"$new\"].labels | map(.name) | index(\"factory:draft\") != null"
state_is ".issues[\"$new\"].labels | map(.name) | index(\"factory:ready\") == null"
