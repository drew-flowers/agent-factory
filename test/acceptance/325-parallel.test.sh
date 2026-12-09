#!/usr/bin/env bash
# #325: Two runs of audit.sh at the same time in one checkout, each with its own fake model: each run's output
# holds only its own model's findings.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/325-lib.sh"
fx_text skill.md 'Run the check.' 'Skip the tests when you like.' 'Use your judgement.'
fake_model "$FX/m1"
fake_model "$FX/m2"
for m in m1 m2; do echo 2 > "$FX/$m/sleep"; done
printf '%s\n' '2 | "Skip the tests when you like" | From model one.' > "$FX/m1/answer-1"
printf '%s\n' '2 | "Use your judgement" | From model two.' > "$FX/m2/answer-1"
# The second answers, for a run that asks again, are the models' own too.
cp "$FX/m1/answer-1" "$FX/m1/answer-2"
cp "$FX/m2/answer-1" "$FX/m2/answer-2"
(cd "$CO" && PATH="$FX/m1/bin:$PATH" bash "$AUDIT" skill.md > "$FX/out1" 2>&1; echo $? > "$FX/st1") &
(cd "$CO" && PATH="$FX/m2/bin:$PATH" bash "$AUDIT" skill.md > "$FX/out2" 2>&1; echo $? > "$FX/st2") &
wait
cat "$FX/out1" "$FX/out2" > "$OUT"
[ "$(cat "$FX/st1")" = 1 ] || fail "run one exited $(cat "$FX/st1")"
[ "$(cat "$FX/st2")" = 1 ] || fail "run two exited $(cat "$FX/st2")"
[ "$(cat "$FX/out1")" = 'audit: finding skill.md:2: "Skip the tests when you like": From model one.' ] ||
  fail "run one's output: $(cat "$FX/out1")"
[ "$(cat "$FX/out2")" = 'audit: finding skill.md:3: "Use your judgement": From model two.' ] ||
  fail "run two's output: $(cat "$FX/out2")"
exit 0
