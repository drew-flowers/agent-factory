#!/usr/bin/env bash
# #109: Given skills/lab/templates/CLAUDE-lab.md, then it says that what the product needs from the lab reaches the
# docs and the issues through /shape.
# "Says": one sentence (split at ". ", with line ends joined) names the lab, the product, the docs, the issues and
# /shape, and says "reach" or "reaches".
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/lab/templates/CLAUDE-lab.md"
[ -f "$f" ] || fail "no skills/lab/templates/CLAUDE-lab.md"
sentences="$(tr '\r\n' '  ' <"$f" | awk '{ gsub(/\. /, ".\n"); print }')"
found=""
while IFS= read -r s; do
  grep -qiE '(^|[^[:alnum:]_])lab([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qiE '(^|[^[:alnum:]_])product([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qiE '(^|[^[:alnum:]_])docs([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qiE '(^|[^[:alnum:]_])issues([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qiE '(^|[^[:alnum:]_])reach(es)?([^[:alnum:]_]|$)' <<<"$s" || continue
  grep -qF '/shape' <<<"$s" || continue
  found=1
done <<<"$sentences"
[ -n "$found" ] || fail "CLAUDE-lab.md doesn't say that what the product needs from the lab reaches the docs and the \
issues through /shape:
$(cat "$f")"
exit 0
