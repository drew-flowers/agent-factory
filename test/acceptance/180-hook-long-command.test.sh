#!/usr/bin/env bash
# #180: The time the test-lock hook takes on a long command grows with the command's length, not its square.
# A command that holds a 1 MB word, in double quotes or in single quotes, takes the hook under 5 seconds. A copy
# of the command one character at a time takes far longer.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
big="$(head -c 1000000 /dev/zero | tr '\0' a)"
for q in '"' "'"; do
  printf 'echo %s%s%s > test/acceptance/5.test.sh' "$q" "$big" "$q" > "$FX/cmd"
  jq -cn --rawfile v "$FX/cmd" --arg c "$WORK" '{tool_name: "Bash", tool_input: {command: $v}, cwd: $c}' \
    > "$FX/input.json" || fail "can't write the input"
  start=$SECONDS
  STATUS=0
  (cd "$WORK" && env -u ACCEPTANCE_DIR -u CLAUDE_PROJECT_DIR bash "$HOOK_SH" < "$FX/input.json") > "$OUT" 2>&1 \
    || STATUS=$?
  took=$((SECONDS - start))
  [ "$STATUS" = 2 ] || fail "a 1 MB word in $q quotes: expected exit 2, got $STATUS"
  [ "$took" -lt 5 ] || fail "a 1 MB word in $q quotes took the hook $took seconds"
done
exit 0
