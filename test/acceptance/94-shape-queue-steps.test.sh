#!/usr/bin/env bash
# #94: Given /shape's workflow, then it says to work on the queue issues that the request names. It lists the queue
# and asks only when the request names none. It closes the queue issue once it records the design.
# Step 1 is the numbered item "1." of the "## Workflow" section; step 5 is "5.". "Says": step 1 has a sentence
# with "names" and "factory:needs-refinement" or "queue", and a sentence with "names none" (or "name none") and
# "ask". Closing: the code in step 5, inline or fenced, has a gh command that sets state=closed
# (25-shape-draft-close runs it).
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/shape/SKILL.md"
step() { awk -v n="$1" '/^## Workflow/{w=1; next} /^## /{w=0} w && $0 ~ "^" n "\\. "{p=1; print; next} p && /^[0-9]+\. /{exit} p{print}' "$f"; }
s1="$(step 1 | tr '\n' ' ' | awk '{ gsub(/\. /, ".\n"); print }')"
[ -n "$s1" ] || fail "no step 1"
grep -iE 'queue|factory:needs-refinement' <<<"$s1" | grep -qi 'names' || fail "step 1 doesn't say to work on the queue issues the request names"
grep -iE 'names? none' <<<"$s1" | grep -qi 'ask' || fail "step 1 doesn't say to list the queue and ask when the request names none"
grep -E '^gh ' <(skill_step_code "$f" 5) | grep -qF 'state=closed' || fail "step 5 has no gh command that closes the queue issue"
exit 0
