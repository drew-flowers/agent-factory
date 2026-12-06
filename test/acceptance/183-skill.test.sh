#!/usr/bin/env bash
# #183: skills/run-milestone/SKILL.md says to run the script with --file when it writes the milestone PR, and to put
# its output in the PR body.
# "Says": in the section "## Finish the milestone", one paragraph or list item (lines up to a blank line, CRs
# dropped, joined) names counts.sh, --file and the body.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/run-milestone/SKILL.md"
[ -f "$f" ] || fail "no $f"
section="$(tr -d '\r' <"$f" | awk '/^## /{ins = ($0 ~ /^## Finish the milestone/); next} ins')"
[ -n "$section" ] || fail "run-milestone has no section '## Finish the milestone'"
paras="$(awk 'BEGIN{RS=""} {gsub(/\n[ \t]*/, " "); print}' <<<"$section")"
found=""
while IFS= read -r p; do
  grep -qF 'counts.sh' <<<"$p" || continue
  grep -qF -- '--file' <<<"$p" || continue
  grep -qiE '(^|[^[:alnum:]_])body([^[:alnum:]_]|$)' <<<"$p" || continue
  found=1
done <<<"$paras"
[ -n "$found" ] || fail "no paragraph of 'Finish the milestone' says to run counts.sh with --file and put its \
output in the PR body. The section:
$section"
exit 0
