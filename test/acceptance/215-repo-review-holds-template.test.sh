#!/usr/bin/env bash
# #215: Given this repo, then REVIEW.md at its root holds the rule that a finding is only what would make the
# product wrong.
# The template, skills/shape/templates/REVIEW.md, holds that rule, and ends with the empty section for a project's
# own rules. "Holds the rule": this repo's REVIEW.md begins with the template, byte for byte, as setup.sh installs
# it, and this repo's own rules follow.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/215-lib.sh"
[ -f "$ROOT/REVIEW.md" ] || fail "no REVIEW.md at the repo's root"
[ -s "$TEMPLATE" ] || fail "no skills/shape/templates/REVIEW.md, or it's empty"
size="$(wc -c < "$TEMPLATE")"
head -c "$size" "$ROOT/REVIEW.md" > "$FX/start"
cmp -s "$FX/start" "$TEMPLATE" || fail "REVIEW.md doesn't begin with skills/shape/templates/REVIEW.md"
exit 0
