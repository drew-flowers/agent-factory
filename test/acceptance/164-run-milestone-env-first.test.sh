#!/usr/bin/env bash
# #164: Given run-milestone's text, then it says: when FACTORY_PARALLEL is set to a whole number of 1 or more, use
# it. Otherwise use PARALLEL from .factory/config, and with neither, use 1.
# "Says": one paragraph of skills/run-milestone/SKILL.md (lines up to a blank line, CRs dropped, joined) names
# `FACTORY_PARALLEL`, "whole number" and "1 or more" (or "one or more"), says "otherwise", names `PARALLEL` and
# .factory/config, and says "neither" followed in the same sentence by "1" (or "one"). All in any case.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/run-milestone/SKILL.md"
[ -f "$f" ] || fail "no $f"
paras="$(tr -d '\r' <"$f" | awk 'BEGIN{RS=""} {gsub(/\n[ \t]*/, " "); print}')"
cand="$(grep -F '`FACTORY_PARALLEL`' <<<"$paras" || true)"
[ -n "$cand" ] || fail "run-milestone doesn't name \`FACTORY_PARALLEL\`"
found=""
while IFS= read -r p; do
  grep -qi 'whole number' <<<"$p" || continue
  grep -qiE '(^|[^[:alnum:]])(1|one) or more' <<<"$p" || continue
  grep -qiE '(^|[^[:alnum:]_])otherwise([^[:alnum:]_]|$)' <<<"$p" || continue
  grep -qF '`PARALLEL`' <<<"$p" || continue
  grep -qF '.factory/config' <<<"$p" || continue
  awk '{ gsub(/\. /, ".\n"); print }' <<<"$p" \
    | grep -qiE '(^|[^[:alnum:]_])neither([^[:alnum:]_]|$).*(^|[^[:alnum:]_.])(1|one)([^[:alnum:]_]|$)' || continue
  found=1
done <<<"$cand"
[ -n "$found" ] || fail "no paragraph of run-milestone says to use FACTORY_PARALLEL when it's a whole number of 1 or \
more, otherwise PARALLEL from .factory/config, and 1 with neither. Paragraphs naming it:
$cand"
exit 0
