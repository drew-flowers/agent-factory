#!/usr/bin/env bash
# #210: Given shape's Workflow, then it tells the agent to ask one question at a time, from the highest link that
# isn't settled.
# "Tells": one sentence of the Workflow (see 210-lib.sh) says to ask "one question at a time", and names the highest
# (or top) link that isn't (is not, or not yet) settled, or the highest unsettled link.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said "to ask one question at a time, from the highest link that isn't settled" \
  '\bask' '\bone question at a time\b' '\b(highest|top(most)?)\b[^.]*\blink\b' \
  "\\blink\\b[^.]*\\b(isn't|is not|not yet|aren't|are not)\\b[^.]*\\bsettled\\b|\\bunsettled\\b"
exit 0
