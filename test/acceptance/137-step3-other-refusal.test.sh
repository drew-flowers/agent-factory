#!/usr/bin/env bash
# #137: Given `work-issue` step 3, then it says that any other refusal is an escalation (step 7).
# One sentence names "any other refusal", a form of "escalate" and step 7.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
source "$(dirname "$0")/137-lib.sh"
text="$(step3)" || exit 1
has_sentence "$text" 'any other refusal' 'escalat' 'step 7' \
  || fail "step 3 doesn't say that any other refusal is an escalation (step 7):
$text"
exit 0
