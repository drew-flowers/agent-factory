#!/usr/bin/env bash
# #164: Given shape's text, then it fills in each issue's **Touches** when PARALLEL or FACTORY_PARALLEL is above 1.
# "Says": a paragraph of skills/shape/SKILL.md (lines up to a blank line, CRs dropped, joined) names Touches,
# `PARALLEL`, `FACTORY_PARALLEL` and "above 1". No paragraph that names Touches and "above 1" leaves out
# `FACTORY_PARALLEL`, so none still says the Touches depend on `.factory/config` alone.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/shape/SKILL.md"
[ -f "$f" ] || fail "no $f"
paras="$(tr -d '\r' <"$f" | awk 'BEGIN{RS=""} {gsub(/\n[ \t]*/, " "); print}')"
cand="$(grep -F 'Touches' <<<"$paras" | grep -iE 'above (1|one)([^[:alnum:]_]|$)' || true)"
[ -n "$cand" ] || fail "no paragraph of shape names Touches and 'above 1'"
grep -F '`PARALLEL`' <<<"$cand" | grep -qF '`FACTORY_PARALLEL`' \
  || fail "no paragraph of shape fills in Touches when \`PARALLEL\` or \`FACTORY_PARALLEL\` is above 1:
$cand"
old="$(grep -vF '`FACTORY_PARALLEL`' <<<"$cand" || true)"
[ -z "$old" ] || fail "a paragraph of shape ties Touches to a setting above 1 without \`FACTORY_PARALLEL\`:
$old"
exit 0
