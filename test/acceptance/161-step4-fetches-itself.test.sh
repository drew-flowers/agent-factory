#!/usr/bin/env bash
# #161: Step 4 fetches the lock tags from origin itself, or comes after the step that does. It refers to no later
# step.
# "Fetches the lock tags from origin": a command of steps 1 to 4 (see 161-lib.sh) runs git fetch from origin with a
# refspec whose source is refs/tags/acceptance/. "Refers to a later step": step 4's text names a step numbered 5 or
# more, or says "next step", "later step" or "step below".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/161-lib.sh"

code="$(steps_code 1 4)"
grep -qE 'git[[:space:]].*fetch[[:space:]].*origin[[:space:]].*refs/tags/acceptance/' <<<"$code" \
  || fail "no command in steps 1 to 4 fetches the lock tags from origin"
read -r from to <<<"$(step_range 4)"
later="$(sed -n "${from},$((to - 1))p" "$VERIFY_PR" \
  | grep -noiE 'steps? ([5-9]|[1-9][0-9])|next step|later step|step below' || true)"
[ -z "$later" ] || fail "step 4 refers to a later step: $later"
exit 0
