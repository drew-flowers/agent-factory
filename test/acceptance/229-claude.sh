#!/usr/bin/env bash
# For the #229 tests: a fake claude that plays both the agent under test and the grader, and logs each call.
# FAKE_CLAUDE_DIR is its folder. Call <k> is logged in $FAKE_CLAUDE_DIR/call-<k>/:
#   args     the arguments, each ended by a NUL
#   stdin    what it read on standard input
#   cwd      its working directory, as pwd -P prints it
#   env      its environment, as env prints it
#   role     agent, for a call with --plugin-dir, or grader for any other
#   mode     new, resume (-r or --resume) or continue (-c or --continue)
#   session  the session: the --resume value, the agent's last session for --continue, the --session-id value, or
#            a new id
# The agent prints a stream-json init line that names the session, runs $FAKE_CLAUDE_DIR/agent.sh if there is one,
# with FAKE_CALL set to the call's folder, prints each line of its output as assistant text, then a result line.
# It exits with the number in agent.status, 0 when there's none.
# The grader prints grade.<g> for its <g>th call if there's one, else grade.
set -u
d="${FAKE_CLAUDE_DIR:?}"
k=$(( $(cat "$d/count" 2>/dev/null || echo 0) + 1 ))
echo "$k" > "$d/count"
c="$d/call-$k"
mkdir -p "$c"
printf '%s\0' "$@" > "$c/args"
if [ -t 0 ]; then : > "$c/stdin"; else cat > "$c/stdin"; fi
pwd -P > "$c/cwd"
env > "$c/env"

role="grader"; mode="new"; session=""
while [ $# -gt 0 ]; do
  case "$1" in
    --plugin-dir) role="agent"; shift ;;
    --plugin-dir=*) role="agent" ;;
    --session-id) session="${2:-}"; shift ;;
    --session-id=*) session="${1#*=}" ;;
    -r | --resume) mode="resume"; resume="${2:-}"; shift ;;
    --resume=*) mode="resume"; resume="${1#*=}" ;;
    -c | --continue) mode="continue" ;;
  esac
  [ $# -gt 0 ] && shift
done
case "$mode" in
  resume) session="$resume" ;;
  continue) session="$(cat "$d/last-session" 2>/dev/null)" ;;
esac
[ -n "$session" ] || session="$(printf '00000000-0000-4000-8000-%012d' "$k")"
echo "$role" > "$c/role"
echo "$mode" > "$c/mode"
echo "$session" > "$c/session"

if [ "$role" = grader ]; then
  g=$(( $(cat "$d/gcount" 2>/dev/null || echo 0) + 1 ))
  echo "$g" > "$d/gcount"
  if [ -f "$d/grade.$g" ]; then cat "$d/grade.$g"; elif [ -f "$d/grade" ]; then cat "$d/grade"; fi
  exit 0
fi

echo "$session" > "$d/last-session"
printf '{"type":"system","subtype":"init","session_id":"%s"}\n' "$session"
: > "$c/agent.out"
if [ -f "$d/agent.sh" ]; then FAKE_CALL="$c" bash "$d/agent.sh" > "$c/agent.out" 2>&1 < /dev/null; fi
while IFS= read -r line || [ -n "$line" ]; do
  jq -cn --arg t "$line" '{type: "assistant", message: {role: "assistant", content: [{type: "text", text: $t}]}}'
done < "$c/agent.out"
printf '{"type":"result","subtype":"success","is_error":false,"session_id":"%s","result":"done"}\n' "$session"
exit "$(cat "$d/agent.status" 2>/dev/null || echo 0)"
