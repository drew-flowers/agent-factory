#!/usr/bin/env bash
# #155: Given `run-milestone`'s step that picks the batch, then it says to run `decision.sh` for each
# `factory:needs-human` issue. For an issue with a decision, it says to remove the label and give the escalation and
# the decision to a fresh builder.
# "The step that picks the batch": the item of the "Each run" section of skills/run-milestone/SKILL.md whose first
# line says "Pick the batch". "Says", in any case: one sentence names `decision.sh`, "each" and
# `factory:needs-human`. One sentence names a decision and says to remove the label: a form of "remove" and either
# "label" or `factory:needs-human`. One sentence names the escalation, the decision and a fresh builder.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
each="$(section "$ROOT/skills/run-milestone/SKILL.md" "Each run")"
n="$(grep -E '^[0-9]+\. ' <<<"$each" | grep -i 'pick the batch' | head -n 1 | cut -d. -f1)"
[ -n "$n" ] || fail "run-milestone's Each run section has no step that picks the batch"
text="$(step "$n" <<<"$each")"
has_sentence "$text" 'decision\.sh' '(^|[^[:alnum:]])each([^[:alnum:]]|$)' 'factory:needs-human' \
  || fail "the step that picks the batch doesn't say to run decision.sh for each factory:needs-human issue:
$text"
has_sentence "$text" 'decision' 'remov' '(label|factory:needs-human)' \
  || fail "the step that picks the batch doesn't say to remove the label from an issue with a decision:
$text"
has_sentence "$text" 'escalation' 'decision' 'fresh builder' \
  || fail "the step that picks the batch doesn't say to give the escalation and the decision to a fresh builder:
$text"
exit 0
