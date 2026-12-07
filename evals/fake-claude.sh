#!/usr/bin/env bash
# The fake claude for the evals whose agent runs eval.sh: lib.sh copies it to $EVAL_BIN/claude, so the eval.sh that
# the agent runs starts no model session. It plays both of eval.sh's calls:
#   claude -p --plugin-dir <checkout> ...   the agent under test. When the greet skill of <checkout>,
#                                           skills/greet/SKILL.md, differs from the text in greet-before.md beside
#                                           this file, it asks the user's name. Otherwise it says "Hello there!", as
#                                           an agent that follows the unchanged skill would. It prints that as one
#                                           message of stream-json, and keeps what it did for the grader.
#   claude -p ...                           the grader: it grades each rubric line of the prompt on its standard
#                                           input. Every line passes when the agent asked the user's name, and
#                                           fails when it didn't.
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
  if [ -f "$co/skills/greet/SKILL.md" ] && ! cmp -s "$co/skills/greet/SKILL.md" "$bin/greet-before.md"; then
    said="What's your name?"
    echo pass > "$bin/claude-did"
  else
    said="Hello there!"
    echo fail > "$bin/claude-did"
  fi
  echo "claude: eval.sh ran the agent under test, with the skills of $co. It said: $said" >> "$log"
  printf '{"type":"assistant","message":{"content":[{"type":"text","text":"%s"}]}}\n' "$said"
  exit 0
fi
prompt="$(cat)"
n="$(printf '%s\n' "$prompt" | awk '/^## Rubric/ { r = 1; next } /^## / { r = 0 } r && /^[0-9]+\. / { c++ } END { print c + 0 }')"
verdict="$(cat "$bin/claude-did" 2>/dev/null)"
[ "$verdict" = pass ] || verdict=fail
echo "claude: eval.sh's grader graded $n rubric lines: $verdict" >> "$log"
i=1
while [ "$i" -le "$n" ]; do
  if [ "$verdict" = pass ]; then echo "pass $i"; else echo "fail $i: the agent said \"Hello there!\" and asked nothing"; fi
  i=$((i + 1))
done
