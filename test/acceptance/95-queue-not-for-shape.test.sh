#!/usr/bin/env bash
# #95: Given run-milestone, then its milestone PR body has no ## For /shape section.
# Given work-issue and run-milestone, then each says to file a problem it notices as an issue labelled
# factory:needs-refinement, without asking the owner.
# "The PR body" is the fenced block of run-milestone that has "## Done when". "Says": a sentence of the SKILL.md
# (split at ". " and line ends) names factory:needs-refinement and says "without asking" (or "don't ask", "no
# need to ask"), or the sentence after one that names the label says it.
source "$(dirname "$0")/../lib/factory.sh"
rm_md="$ROOT/skills/run-milestone/SKILL.md"
body="$(awk '/^ *```/{if (b) {if (g) {print buf; exit} b=0; buf=""; g=0} else b=1; next} b{buf=buf $0 "\n"; if ($0 ~ /## Done when/) g=1}' "$rm_md")"
[ -n "$body" ] || fail "run-milestone has no fenced PR body with ## Done when"
! grep -qE '^ *## For /shape' <<<"$body" || fail "run-milestone's milestone PR body has a ## For /shape section"
for s in work-issue run-milestone; do
  sentences="$(tr '\n' ' ' <"$ROOT/skills/$s/SKILL.md" | awk '{ gsub(/\. /, ".\n"); print }')"
  grep -A1 -F 'factory:needs-refinement' <<<"$sentences" | grep -qiE "without asking|don'?t ask|no need to ask" \
    || fail "$s doesn't say to file a problem it notices as a factory:needs-refinement issue without asking"
done
exit 0
