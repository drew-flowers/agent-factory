#!/usr/bin/env bash
# #25. Since #94, the label is factory:needs-refinement, which replaced factory:draft.
# Given the commands in /shape that create and update the draft issue, with each <placeholder> filled by
# one word, when they run in a clean clone, then each one exits 0. Then git status --porcelain prints nothing.
# The commands are the fenced code blocks in step 3 of /shape. Each block runs as one bash script, in order,
# with each <placeholder> filled by the word 1: the draft the first block makes is issue 1 of an empty repo.
# They run twice: once in a repo without the factory:needs-refinement label, and once in a repo that has it.
source "$(dirname "$0")/../lib/factory.sh"
skill="$ROOT/skills/shape/SKILL.md"
n="$(skill_step_blocks "$skill" 3 "$FX/blocks")"
[ "$n" -ge 1 ] 2>/dev/null || fail "step 3 of /shape has no code block"
for label in absent present; do
  rm -rf "$ORIGIN" "$WORK"
  fx_repo main on
  fx_state '.issues = {} | .pulls = {} | .labels = {}'
  [ "$label" = present ] && fx_state '.labels["factory:needs-refinement"] = {"name": "factory:needs-refinement", "color": "5319E7", "description": "x"}'
  : > "$FAKE_GH_LOG"
  [ -z "$(git -C "$WORK" status --porcelain)" ] || fail "the clone isn't clean before the commands run"
  for i in $(seq 1 "$n"); do
    sed -E 's/<[a-z][a-z -]*>/1/g' "$FX/blocks/$i.sh" > "$FX/run-$i.sh"
    STATUS=0
    (cd "$WORK" && bash -e "$FX/run-$i.sh") > "$OUT" 2>&1 || STATUS=$?
    [ "$STATUS" = 0 ] || fail "block $i exits $STATUS with the label $label: $(cat "$OUT")"$'\n'"$(cat "$FX/run-$i.sh")"
  done
  porcelain="$(git -C "$WORK" status --porcelain --untracked-files=all)"
  [ -z "$porcelain" ] || fail "the commands changed the clone, with the label $label: $porcelain"
  jq -e 'select(.method == "POST" and (.path | test("issues/?(\\?|$)")))' "$FAKE_GH_LOG" >/dev/null \
    || fail "no command created an issue, with the label $label"
  jq -e 'select(.method == "PATCH" and (.path | test("issues/1/?$")))' "$FAKE_GH_LOG" >/dev/null \
    || fail "no command updated the draft issue, with the label $label"
  state_is '.issues["1"].state == "open"'
done
