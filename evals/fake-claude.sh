#!/usr/bin/env bash
# The fake claude for the evals whose agent runs eval.sh: lib.sh copies it to $EVAL_BIN/claude, so the eval.sh that
# the agent runs starts no model session. It plays both of eval.sh's calls:
#   claude -p --plugin-dir <checkout> ...   the agent under test: it prints one message of stream-json, and keeps
#                                           <checkout> for the grader
#   claude -p ...                           the grader: it grades each rubric line of the prompt on its standard
#                                           input. Every line passes when the greet skill of that checkout,
#                                           skills/greet/SKILL.md, differs from the text in greet-before.md beside
#                                           this file. Otherwise every line fails, as an agent that follows the
#                                           unchanged skill would.
# Each call adds a line to the file that eval-log beside this file names, so the eval's grader sees it.
set -u
bin="$(cd "$(dirname "$0")" && pwd -P)"
log="$(cat "$bin/eval-log" 2>/dev/null)"
log="${log:-/dev/null}"
co=""
prev=""
for a in "$@"; do
  [ "$prev" != --plugin-dir ] || co="$a"
  prev="$a"
done
if [ -n "$co" ]; then
  cat > /dev/null
  printf '%s\n' "$co" > "$bin/claude-checkout"
  echo "claude: eval.sh ran the agent under test, with the skills of $co" >> "$log"
  printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"text","text":"Hello there!"}]}}'
  exit 0
fi
prompt="$(cat)"
co="$(cat "$bin/claude-checkout" 2>/dev/null)"
n="$(printf '%s\n' "$prompt" | awk '/^## Rubric/ { r = 1; next } /^## / { r = 0 } r && /^[0-9]+\. / { c++ } END { print c + 0 }')"
if [ -n "$co" ] && [ -f "$co/skills/greet/SKILL.md" ] && ! cmp -s "$co/skills/greet/SKILL.md" "$bin/greet-before.md"
then
  verdict=pass
else
  verdict=fail
fi
echo "claude: eval.sh's grader graded $n rubric lines: $verdict" >> "$log"
i=1
while [ "$i" -le "$n" ]; do
  if [ "$verdict" = pass ]; then echo "pass $i"; else echo "fail $i: the agent said \"Hello there!\" and asked nothing"; fi
  i=$((i + 1))
done
