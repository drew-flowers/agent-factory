#!/usr/bin/env bash
# #73, #182: The lines of a verdict's comment, as skills/verify-pr/SKILL.md gives them.
# #73: It doesn't say the verdict is the comment's last line. It says the verdict is a line of its own, and that
# other lines may follow it. "Doesn't say last line": no "last line" in the file, in any case. "A line of its own"
# and "may follow": those phrases, in any case, in the step that records the verdict, the one that holds
# "factory-verdict:".
# #182: It says that a fail verdict's comment holds one line "factory-cause: <cause>" for each finding, each on a
# line of its own, before the verdict line. "Says": one paragraph of the file (see 182-lib.sh) names
# "factory-cause: <cause>", a fail verdict, each finding, and puts the cause lines before (or above) the verdict
# line. A sentence that names factory-cause also says that each cause line is a line of its own (or on its own
# line).
# #182: It lists the five causes, each with what it means: `criterion` (the criterion was unclear or wrong), `test`
# (a locked test was wrong or weak), `check` (a tool could have caught it), `code` (a plain fault in the code) and
# `tooling` (CI or the environment). "Lists ... with what it means": a line of the file holds the cause in backticks
# and the words of its meaning.
# #182: It says that a pass or a `human` verdict holds no factory-cause: line. "Says": one sentence of the file names
# factory-cause, pass and human, and says "no", "not", "never", "without" or "nor". Or it says so of each of the two
# verdicts in a sentence of its own.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/182-lib.sh"
f="$VERIFY_PR"

# The verdict line.
grep -qi 'last line' "$f" && fail "verify-pr still says last line: $(grep -ni 'last line' "$f")"
step="$(awk '/^[0-9]+\. /{if (has) {print buf; exit} buf=""} {buf=buf $0 "\n"} /factory-verdict:/{has=1} END{if (has) print buf}' "$f")"
[ -n "$step" ] || fail "no step holds factory-verdict:"
grep -qi 'line of its own' <<<"$step" || fail "the verdict step doesn't say the verdict is a line of its own"
grep -qi 'may follow' <<<"$step" || fail "the verdict step doesn't say other lines may follow it"

# The cause lines.
grep -qF 'factory-cause: <cause>' "$VERIFY_PR" || fail "verify-pr doesn't name the line 'factory-cause: <cause>'"
said -p "that a fail verdict's comment holds a factory-cause line for each finding, before the verdict line" \
  'factory-cause: <cause>' '\bfail' '(each|every|per) finding' \
  '(before|above|ahead of|precede[sd]?)[^.]*verdict line'
said "that each factory-cause line is a line of its own" \
  'factory-cause' '(line of its own|own line|lines of their own)'

# The five causes.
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

# No cause line on a pass or human verdict.
neg='\b(no|not|never|without|nor)\b'
if ! grep -iE 'factory-cause' <<<"$(sentences)" | grep -iE '\bpass\b' | grep -iE '\bhuman\b' | grep -qiE "$neg"; then
  said "that a pass verdict holds no factory-cause: line" 'factory-cause' '\bpass\b' "$neg"
  said "that a human verdict holds no factory-cause: line" 'factory-cause' '\bhuman\b' "$neg"
fi
exit 0
