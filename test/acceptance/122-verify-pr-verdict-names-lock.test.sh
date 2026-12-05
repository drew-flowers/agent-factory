#!/usr/bin/env bash
# #122: Given the text of verify-pr, then the verdict line that it tells the verifier to write has the three fields
# "factory-verdict: <pass|fail|human> <full-commit-sha> <lock>". The text says that <lock> is the newest lock on
# origin that the verifier judged.
# "The verdict line": a line of skills/verify-pr/SKILL.md that is that text, after its indent. No line that starts
# with "factory-verdict:" has more or fewer fields. "Says": a sentence (split at ". " and line ends) of the step
# that holds the verdict line names "<lock>", "newest lock", "origin" and "judged", in any case.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/verify-pr/SKILL.md"
lines="$(sed -e $'s/\r$//' -e 's/^[[:space:]]*//' "$f" | grep '^factory-verdict:')"
grep -qxF 'factory-verdict: <pass|fail|human> <full-commit-sha> <lock>' <<<"$lines" \
  || fail "verify-pr has no verdict line with the three fields. Its verdict lines: $lines"
other="$(awk 'NF != 4' <<<"$lines")"
[ -z "$other" ] || fail "verify-pr has a verdict line that doesn't have three fields: $other"
step="$(awk '/^[0-9]+\. /{if (has) {print buf; exit} buf=""} {buf=buf $0 "\n"} /factory-verdict:/{has=1} END{if (has) print buf}' "$f")"
[ -n "$step" ] || fail "no step holds factory-verdict:"
awk '{ gsub(/\. /, ".\n"); print }' <<<"$step" | grep -F '<lock>' | grep -i 'newest lock' | grep -i 'origin' \
  | grep -qi 'judged' || fail "the verdict step doesn't say that <lock> is the newest lock on origin that the verifier judged"
exit 0
