#!/usr/bin/env bash
# #155: Given `work-issue` step 6 and `run-milestone`'s section on building a batch, then each says that a `human`
# verdict goes to the gate, as a pass does.
# "Step 6": item 6 of the Workflow section of skills/work-issue/SKILL.md. "The section on building a batch": the
# "Building a batch" section of skills/run-milestone/SKILL.md. "Says", in any case: one sentence of each names a
# `human` verdict (the word human, in backticks or followed by "verdict"), the gate, and a pass.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
human='(`human`|human verdict)'
work="$(section "$ROOT/skills/work-issue/SKILL.md" Workflow | step 6)"
[ -n "$work" ] || fail "work-issue has no step 6 in its Workflow section"
has_sentence "$work" "$human" 'gate' 'pass' \
  || fail "work-issue step 6 doesn't say that a \`human\` verdict goes to the gate, as a pass does:
$work"
batch="$(section "$ROOT/skills/run-milestone/SKILL.md" "Building a batch")"
[ -n "$batch" ] || fail "run-milestone has no Building a batch section"
has_sentence "$batch" "$human" 'gate' 'pass' \
  || fail "run-milestone's Building a batch section doesn't say that a \`human\` verdict goes to the gate, as a pass does:
$batch"
exit 0
