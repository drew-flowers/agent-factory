# shellcheck shell=bash
# For the #161 test. Source it after test/lib/factory.sh.
# A step of verify-pr runs from the line that starts with its number, such as "4. ", to the line before the one that
# starts with the next number. Its commands are each line of a fenced block in that range, and each inline code span
# there that runs git, in the order of the text.

VERIFY_PR="$ROOT/skills/verify-pr/SKILL.md"

# step_range <n>: print the first line of step <n> and the first line of step <n>+1, separated by a space.
step_range() {
  local from to
  from="$(grep -nE "^$1\. " "$VERIFY_PR" | head -n 1 | cut -d: -f1)"
  to="$(grep -nE "^$(($1 + 1))\. " "$VERIFY_PR" | head -n 1 | cut -d: -f1)"
  { [ -n "$from" ] && [ -n "$to" ]; } || fail "setup: verify-pr has no step $1 followed by a step $(($1 + 1))"
  echo "$from $to"
}

# steps_code <first step> <last step>: print the commands of those steps, one a line, in the order of the text.
steps_code() {
  local from to
  read -r from _ <<<"$(step_range "$1")"
  read -r _ to <<<"$(step_range "$2")"
  md_code "$VERIFY_PR" | while IFS=$'\t' read -r n code; do
    { [ "$n" -ge "$from" ] && [ "$n" -lt "$to" ]; } || continue
    if [ "$(sed -n "${n}p" "$VERIFY_PR")" = "$code" ]; then
      printf '%s\n' "$code"
    elif [[ "$code" =~ ^[[:space:]]*git[[:space:]] ]]; then
      printf '%s\n' "$code"
    fi
  done
}
