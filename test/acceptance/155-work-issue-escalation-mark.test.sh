#!/usr/bin/env bash
# #155: Given `work-issue` step 7, then it says that the escalation comment starts with `factory-escalation:`.
# "Step 7": item 7 of the Workflow section of skills/work-issue/SKILL.md. "Says": one of its sentences names a
# comment, a form of "start" and the mark `factory-escalation:`, in any case.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
text="$(section "$ROOT/skills/work-issue/SKILL.md" Workflow | step 7)"
[ -n "$text" ] || fail "work-issue has no step 7 in its Workflow section"
has_sentence "$text" 'comment' 'start' 'factory-escalation:' \
  || fail "work-issue step 7 doesn't say that the escalation comment starts with \`factory-escalation:\`:
$text"
exit 0
