#!/usr/bin/env bash
# #210: Given skills/shape/SKILL.md, then its Workflow tells the agent to build the purpose chain before it asks the
# owner anything.
# "Tells": one sentence of the Workflow (see 210-lib.sh) says to build the purpose chain, and has "before" followed
# by a form of "ask" and then "anything" or "any question".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said "to build the purpose chain before it asks the owner anything" \
  '\bbuild' '\bpurpose chain\b' '\bbefore\b.*\bask(s|ing)?\b.*\b(anything|any questions?)\b'
exit 0
