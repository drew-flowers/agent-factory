#!/usr/bin/env bash
# #73: Given skills/verify-pr/SKILL.md, then it doesn't say the verdict is the comment's last line. It says the
# verdict is a line of its own, and that other lines may follow it.
# "Doesn't say last line": no "last line" in the file, in any case. "A line of its own" and "may follow": those
# phrases, in any case, in the step that records the verdict, the one that holds "factory-verdict:".
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/verify-pr/SKILL.md"
grep -qi 'last line' "$f" && fail "verify-pr still says last line: $(grep -ni 'last line' "$f")"
step="$(awk '/^[0-9]+\. /{if (has) {print buf; exit} buf=""} {buf=buf $0 "\n"} /factory-verdict:/{has=1} END{if (has) print buf}' "$f")"
[ -n "$step" ] || fail "no step holds factory-verdict:"
grep -qi 'line of its own' <<<"$step" || fail "the verdict step doesn't say the verdict is a line of its own"
grep -qi 'may follow' <<<"$step" || fail "the verdict step doesn't say other lines may follow it"
exit 0
