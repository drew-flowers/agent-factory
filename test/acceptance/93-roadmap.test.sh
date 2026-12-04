#!/usr/bin/env bash
# #93: Given docs/roadmap.md, then it has SPEC.md's milestones, in order, with the same titles, and no Later list.
# #117 relaxed it so /shape can add milestones: the first four milestones are "The factory tests itself", "Locks are
# tags", "No unproven pass" and "Specs live with the code", in that order, and any milestones may follow them.
# "The milestones": the numbered items whose title is in bold, such as "1. **The factory tests itself**". "No
# Later list": no heading that contains "Later". ROADMAP names another file to check, for #117's tests.
source "$(dirname "$0")/../lib/factory.sh"
f="${ROADMAP:-$ROOT/docs/roadmap.md}"
[ -f "$f" ] || fail "no roadmap at $f"
want="$(printf '%s\n' "The factory tests itself" "Locks are tags" "No unproven pass" "Specs live with the code")"
got="$(sed -nE 's/^[0-9]+\. \*\*([^*]+)\*\*.*/\1/p' "$f" | head -n 4)"
[ "$got" = "$want" ] || fail "the first four milestones aren't the ones milestones 1 to 4 built, in order:
$(diff <(echo "$want") <(echo "$got"))"
! grep -qE '^#+ .*Later' "$f" || fail "the roadmap has a Later heading"
exit 0
