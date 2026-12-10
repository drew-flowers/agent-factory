# shellcheck shell=bash
# For the tests that #319 made cheap: stubs for the slow steps of .factory/check.sh, and edits of the fake GitHub's
# state that run as one jq call. Source test/lib/factory.sh first.

# stub_shellcheck: put a shellcheck first on PATH that passes at once, for a test that isn't about shellcheck.
stub_shellcheck() {
  mkdir -p "$FX/stubbin"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$FX/stubbin/shellcheck"
  chmod +x "$FX/stubbin/shellcheck"
  PATH="$FX/stubbin:$PATH"
}

# stub_ste_lint <checkout>: make the checkout's skills/ste/tools/ste-lint.py a script whose selftest passes at once,
# for a test that isn't about the ste-lint step. The real selftest takes seconds.
stub_ste_lint() {
  mkdir -p "$1/skills/ste/tools"
  printf 'import sys\nsys.exit(0)\n' > "$1/skills/ste/tools/ste-lint.py"
}

# The definition of fx_state from test/lib/factory.sh, to put back after a batch.
STATE_FX_STATE="$(declare -f fx_state)"

# state_batch: from now on, fx_state keeps each edit of the fake GitHub's state, and state_apply makes them all, in
# order, in one jq call. Helpers such as m_issue and m_comment call fx_state, so they batch too. Each edit's --arg
# and --argjson values stay its own.
state_batch() {
  STATE_PROG='.'
  fx_state() { state_queue "$@"; }
}

# state_apply: make the edits kept since state_batch, and give fx_state back its own definition.
state_apply() {
  eval "$STATE_FX_STATE"
  fx_state "$STATE_PROG"
}

# json_string <text>: print <text> as a JSON string.
json_string() {
  local s="$1"
  s="${s//\\/\\\\}"; s="${s//\"/\\\"}"
  s="${s//$'\n'/\\n}"; s="${s//$'\r'/\\r}"; s="${s//$'\t'/\\t}"
  printf '"%s"' "$s"
}

# state_queue [--arg <name> <text> | --argjson <name> <json>]... <filter>: keep one edit, as jq would run it with
# these arguments.
state_queue() {
  local binds=""
  while [ "$#" -gt 1 ]; do
    case "$1" in
      --arg) binds="$binds$(json_string "$3") as \$$2 | " ;;
      --argjson) binds="$binds($3) as \$$2 | " ;;
      *) fail "state_queue: can't batch the jq argument $1" ;;
    esac
    shift 3
  done
  STATE_PROG="$STATE_PROG | ($binds($1))"
}
