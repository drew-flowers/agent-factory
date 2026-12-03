#!/usr/bin/env bash
# #61: Given work-issue's step 3, it says lock-tests.sh posts a lock comment and a workflow creates the tag.
# Step 3 is the numbered item "3." in the Workflow list. It names lock-tests.sh, a comment, a workflow and a tag.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/work-issue/SKILL.md"
step="$(awk '/^## Workflow/{w=1; next} /^## /{w=0} w && /^3\. /{p=1; print; next} p && /^[0-9]+\. /{exit} p{print}' "$f")"
[ -n "$step" ] || fail "no step 3 in $f"
for word in lock-tests.sh comment workflow tag; do
  grep -qiF "$word" <<<"$step" || fail "step 3 doesn't mention '$word': $step"
done
exit 0
