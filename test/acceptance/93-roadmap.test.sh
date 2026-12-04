#!/usr/bin/env bash
# #93: Given docs/roadmap.md, then it has SPEC.md's 6 milestones, in order, with the same titles, and no Later list.
# "The milestones": the numbered items whose title is in bold, such as "1. **The factory tests itself**". "No
# Later list": no heading that contains "Later".
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/docs/roadmap.md"
[ -f "$f" ] || fail "no docs/roadmap.md"
want="$(printf '%s\n' "The factory tests itself" "Locks are tags" "No unproven pass" "Specs live with the code" \
  "Easy to adopt" "Runs on a schedule")"
got="$(sed -nE 's/^[0-9]+\. \*\*([^*]+)\*\*.*/\1/p' "$f")"
[ "$got" = "$want" ] || fail "the milestones aren't SPEC.md's 6, in order:
$(diff <(echo "$want") <(echo "$got"))"
! grep -qE '^#+ .*Later' "$f" || fail "docs/roadmap.md has a Later heading"
exit 0
