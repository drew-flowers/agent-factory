#!/usr/bin/env bash
# #666: The interface factory-escape: in the skills.
# - The line that /bug's step 4 gives is one that counts.sh counts, in the section "## Escape".
# - "What never changes" of the ste skill, and step 4 of /bug, name the factory-escape: lines.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/666-lib.sh"
m_issue 60 8

step4="$(awk '/^4\. \*\*File it/ { on = 1 } /^5\. / { on = 0 } on' "$ROOT/skills/bug/SKILL.md")"
[ -n "$step4" ] || fail "no step 4 in the bug skill"
form="$(grep -o 'factory-escape: #<[^`]*breaks=#<[^>`]*>' <<<"$step4" | head -n 1)"
[ -n "$form" ] || fail "step 4 gives no escape line"
line="$(sed -e "s/#<PR>/#30/" -e "s/<commit[^>]*>/$SHA/" -e 's/<pass|human>/pass/' -e 's/<yes|no>/no/' \
  -e 's/breaks=#<[^>]*>/breaks=#12/' <<<"$form")"
grep -qF '## Escape' <<<"$step4" || fail "step 4 doesn't name the section ## Escape"
e_issue 9 null open "## Escape
$line" type:bug
run_counts 8
expect_status 0
expect_escapes 'Verifier escapes: 1 (pass: 1, 1 not noted. human: 0, 0 not noted)' \
  "- #9: PR #30, verdict pass, not noted, breaks #12 ($(e_url 9))"

keeps="$(awk '/^## / { on = ($0 == "## What never changes") } on' "$ROOT/skills/ste/SKILL.md")"
[ -n "$keeps" ] || fail "the ste skill has no section What never changes"
grep -qF 'factory-escape:' <<<"$keeps" || fail "What never changes doesn't name factory-escape:"
grep -E 'Invoke the `ste` skill' <<<"$step4" | grep -qF 'factory-escape:' \
  || fail "step 4's list of what ste leaves as it is doesn't name factory-escape:"
exit 0
