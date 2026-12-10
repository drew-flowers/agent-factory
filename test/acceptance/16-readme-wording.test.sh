#!/usr/bin/env bash
# #16, #109: The wording of README.md.
# #16: README.md contains BASE_BRANCH=develop.
# #109: Given the step about /shape in README.md, then it says that /shape writes specs, ADRs and a roadmap in the
# docs folder. It also says that /shape writes the issues for the next milestone.
# "The step about /shape": a numbered list item of README.md, with its continuation lines, that names `/shape` and
# says "writes". "Says": the item names specs, ADRs, a roadmap, the docs folder (docs/ or "docs folder"), issues
# and "the next milestone", in any case and across line breaks.
source "$(dirname "$0")/../lib/factory.sh"
readme="$ROOT/README.md"
[ -f "$readme" ] || fail "no README.md"
grep -qF 'BASE_BRANCH=develop' "$readme" || fail "README.md doesn't contain BASE_BRANCH=develop"

# Each numbered item on one line, its continuation lines joined to it.
items="$(tr -d '\r' <"$readme" | awk '
  /^ ? ? ?[0-9]+[.)][ \t]/ { if (it != "") print it; it = $0; next }
  it != "" && /^[ \t]*$/ { print it; it = ""; next }
  it != "" && /^[ \t]+[^ \t]/ { it = it " " $0; next }
  it != "" { print it; it = "" }
  END { if (it != "") print it }')"
step="$(grep -F '`/shape`' <<<"$items" | grep -iE '(^|[^[:alnum:]_])writes([^[:alnum:]_]|$)' || true)"
[ -n "$step" ] || fail "README.md has no numbered step that names \`/shape\` and says what it writes"
found=""
while IFS= read -r s; do
  grep -qiE '(^|[^[:alnum:]_])specs?([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qiE '(^|[^[:alnum:]_])ADRs?([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qiE '(^|[^[:alnum:]_])roadmaps?([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qiE '(^|[^[:alnum:]_/])docs(/|`?[[:space:]]+folder)' <<<"$s" || continue
  grep -qiE '(^|[^[:alnum:]_])issues([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qiE 'next[[:space:]]+milestone' <<<"$s" || continue
  found=1
done <<<"$step"
[ -n "$found" ] || fail "README.md's /shape step doesn't say it writes specs, ADRs and a roadmap in the docs folder, \
and the issues for the next milestone:
$step"
exit 0
