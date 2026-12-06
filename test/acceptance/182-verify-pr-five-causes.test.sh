#!/usr/bin/env bash
# #182: Given skills/verify-pr/SKILL.md, then it lists the five causes, each with what it means: `criterion` (the
# criterion was unclear or wrong), `test` (a locked test was wrong or weak), `check` (a tool could have caught it),
# `code` (a plain fault in the code) and `tooling` (CI or the environment).
# "Lists ... with what it means": a line of the file holds the cause in backticks and the words of its meaning.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/182-lib.sh"
text="$(tr -d '\r' <"$VERIFY_PR")"
# cause <name> <what> <pattern>...: a line holds `<name>` and matches every grep -iE <pattern>.
cause() {
  local name="$1" what="$2" l
  shift 2
  l="$(grep -F -- "\`$name\`" <<<"$text")"
  [ -n "$l" ] || fail "verify-pr doesn't list the cause \`$name\`"
  while [ "$#" -gt 0 ]; do
    l="$(grep -iE -- "$1" <<<"$l")"
    shift
  done
  [ -n "$l" ] || fail "verify-pr doesn't say that \`$name\` means $what"
}
cause criterion "the criterion was unclear or wrong" 'unclear' 'wrong'
cause test "a locked test was wrong or weak" 'locked test' 'wrong' 'weak'
cause check "a tool could have caught it" 'tool' 'caught|catch'
cause code "a plain fault in the code" 'plain fault' 'in the code'
cause tooling "CI or the environment" '\bCI\b' 'environment'
exit 0
