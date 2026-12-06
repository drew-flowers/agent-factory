#!/usr/bin/env bash
# #164: Given run-milestone's text, then it says that a run ignores FACTORY_PARALLEL with any other value, and
# tells the owner which value it used.
# "Says": one paragraph of skills/run-milestone/SKILL.md (lines up to a blank line, CRs dropped, joined) names
# `FACTORY_PARALLEL`, has a sentence (split at ". ") that says "ignore" (or "ignores") and "any other value", and a
# sentence that names the owner and "value" and says "used" (or "uses"). All in any case.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/run-milestone/SKILL.md"
[ -f "$f" ] || fail "no $f"
paras="$(tr -d '\r' <"$f" | awk 'BEGIN{RS=""} {gsub(/\n[ \t]*/, " "); print}')"
cand="$(grep -F '`FACTORY_PARALLEL`' <<<"$paras" || true)"
[ -n "$cand" ] || fail "run-milestone doesn't name \`FACTORY_PARALLEL\`"
found=""
while IFS= read -r p; do
  s="$(awk '{ gsub(/\. /, ".\n"); print }' <<<"$p")"
  grep -iE '(^|[^[:alnum:]_])ignores?([^[:alnum:]_]|$)' <<<"$s" | grep -qi 'any other value' || continue
  grep -iE '(^|[^[:alnum:]_])owner' <<<"$s" | grep -iE '(^|[^[:alnum:]_])value' \
    | grep -qiE '(^|[^[:alnum:]_])(used|uses)([^[:alnum:]_]|$)' || continue
  found=1
done <<<"$cand"
[ -n "$found" ] || fail "no paragraph of run-milestone says a run ignores FACTORY_PARALLEL with any other value and \
tells the owner which value it used. Paragraphs naming it:
$cand"
exit 0
