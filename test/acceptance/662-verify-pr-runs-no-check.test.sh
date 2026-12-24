#!/usr/bin/env bash
# #662: skills/verify-pr/SKILL.md. Step 2 names no .factory/check.sh. Step 3: the verifier runs no check on the PR's
# head, because the gate runs the whole check on the commit that merges. It reads each locked test, and judges what
# the test proves. Step 4: a type:bug issue runs base-check.sh, with a result for each exit status. Step 8 and "A
# round after a fail verdict": a failed check is no reason for a fail verdict, no round runs the check on the head,
# and a later round compares the PR's own change at the two heads, each against its base.
source "$(dirname "$0")/../lib/factory.sh"
SKILL="$ROOT/skills/verify-pr/SKILL.md"

# step <n>: the text of step <n> of the Workflow.
step() { awk -v a="^$1\\\\. " -v b="^$(($1 + 1))\\\\. " '$0 ~ b || /^## A round/ { on = 0 } $0 ~ a { on = 1 } on' "$SKILL"; }
round="$(awk '/^## / { on = ($0 == "## A round after a fail verdict") } on' "$SKILL")"
# says <what> <text> <words>
says() { grep -qiF -- "$3" <<<"$2" || fail "$1 doesn't say: $3"; }

! step 2 | grep -qF 'check.sh' || fail "step 2 still names .factory/check.sh"

says "step 3" "$(step 3)" "no check on the PR's head"
says "step 3" "$(step 3)" "the gate runs the whole check on the commit that merges"
says "step 3" "$(step 3)" "each locked test"
says "step 3" "$(step 3)" "what it proves"
! step 3 | grep -qF 'check.sh' || fail "step 3 still names .factory/check.sh"

says "step 4" "$(step 4)" 'base-check.sh <base> <N>'
says "step 4" "$(step 4)" "On exit 0, the PR fails"
says "step 4" "$(step 4)" "On exit 1, the PR fails unless each failure is an assertion of a new test that shows the symptom"
says "step 4" "$(step 4)" "On exit 2, post no verdict, and return the reason"

! step 8 | grep -qiF 'the check fails' || fail "step 8 still fails a PR for a failed check"
says "step 8" "$(step 8)" "A failed check is no reason for a \`fail\` verdict"

! grep -qiE 'run the check|check\.sh' <<<"$round" || fail "a round after a fail verdict still runs the check"
says "the round" "$round" "no round runs the check on the head"
says "the round" "$round" "each against its base"
says "the round" "$round" 'git diff origin/<base>...<last head>'
says "the round" "$round" 'git diff origin/<base>...<head>'
says "the round" "$round" "only a rebase brought in is no new commit of the PR"
exit 0
