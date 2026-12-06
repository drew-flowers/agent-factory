#!/usr/bin/env bash
# #161: Step 4 fetches the lock tags from origin itself, or comes after the step that does. It refers to no later
# step.
# "Fetches the lock tags from origin": a command of steps 1 to 4 (see 161-lib.sh) runs git fetch from origin with a
# refspec whose source is refs/tags/acceptance/, and it comes before step 4's first command that checks out the
# tests. "Refers to a later step": step 4's text names a step numbered 5 or more, or says "next step", "later step"
# or "step below".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/161-lib.sh"

code="$(steps_code 1 4)"
fetch="$(grep -nE 'git[[:space:]].*fetch[[:space:]].*origin[[:space:]].*refs/tags/acceptance/' <<<"$code" \
  | head -n 1 | cut -d: -f1)"
[ -n "$fetch" ] || fail "no command in steps 1 to 4 fetches the lock tags from origin"
before4="$(steps_code 1 3 | grep -c . || true)"
checkout="$(steps_code 4 4 | grep -nF 'checkout' | head -n 1 | cut -d: -f1)"
[ -n "$checkout" ] || fail "step 4 has no command that checks out the tests"
[ "$fetch" -lt $((before4 + checkout)) ] || fail "step 4 checks out the tests before any step fetches the lock tags"
read -r from to <<<"$(step_range 4)"
later="$(sed -n "${from},$((to - 1))p" "$VERIFY_PR" \
  | grep -noiE 'steps? ([5-9]|[1-9][0-9])|next step|later step|step below' || true)"
[ -z "$later" ] || fail "step 4 refers to a later step: $later"
exit 0
