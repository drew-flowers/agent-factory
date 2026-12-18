# shellcheck shell=bash
# For the #516 tests: a fake CLAUDE_CONFIG_DIR with transcripts, and a way to run usage.sh. Source test/lib/factory.sh first.
USAGE="$ROOT/skills/run-milestone/tools/usage.sh"
CCD="$FX/claude"
PROJ="$CCD/projects/-work-repo"
SESSION=11111111-1111-4111-8111-111111111111
SESSION_FILE="$PROJ/$SESSION.jsonl"
export SESSION_FILE
AGENTS="$PROJ/$SESSION/subagents"

# u_reset: an empty config dir with one project folder.
u_reset() {
  rm -rf "$CCD"
  mkdir -p "$PROJ" "$AGENTS"
}

# u_req <file> <message id> <model> <input> <cache write 5m> <cache write 1h> <cache read> <output> [timestamp]
# Append one line that holds a request's usage.
u_req() {
  printf '{"type":"assistant","timestamp":"%s","message":{"model":"%s","id":"%s","role":"assistant","usage":{"input_tokens":%s,"cache_creation_input_tokens":%s,"cache_read_input_tokens":%s,"output_tokens":%s,"cache_creation":{"ephemeral_5m_input_tokens":%s,"ephemeral_1h_input_tokens":%s}}}}\n' \
    "${9:-2026-12-17T10:00:00.000Z}" "$3" "$2" "$4" "$(($5 + $6))" "$7" "$8" "$5" "$6" >> "$1"
}

# u_run_in <config dir> <args...>: run usage.sh with that config dir. Sets OUT and STATUS.
u_run_in() {
  local dir="$1"
  shift
  CLAUDE_CONFIG_DIR="$dir" bash "$USAGE" "$@" > "$OUT" 2> "$OUT.err"
  STATUS=$?
}

# u_run <args...>: run usage.sh in the fake config dir.
u_run() { u_run_in "$CCD" "$@"; }

u_expect_status() { [ "$STATUS" = "$1" ] || fail "usage.sh exited $STATUS, expected $1. stderr: $(cat "$OUT.err")"; }

# u_expect_lines <line>...: the output is exactly these lines, in any order.
u_expect_lines() {
  local want got
  want="$(printf '%s\n' "$@" | sort)"
  got="$(sort "$OUT")"
  [ "$got" = "$want" ] || fail "expected these lines:
$want
but usage.sh printed:
$got"
}

# u_meta <agent id> [parent agent id]: write the agent's meta file, as Claude Code does. With a parent, another
# subagent started it. With none, the session started it.
u_meta() {
  printf '{"agentType":"general-purpose","description":"/verify-pr"%s}\n' "${2:+,\"parentAgentId\":\"$2\"}" \
    > "$AGENTS/agent-$1.meta.json"
}
