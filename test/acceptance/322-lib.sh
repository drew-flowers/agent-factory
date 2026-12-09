# shellcheck shell=bash
# For the #322 tests of the test-lock hook. Source test/lib/factory.sh first.

# fx322_locked: the clone on branch issue-5-change, with test/acceptance/5.test.sh committed, the lock tag
# acceptance/5, and the files a.sh and src/b.sh, which no lock holds.
fx322_locked() {
  fx_repo main on
  fx_locked_checkout 5
  echo 'echo a' > "$WORK/a.sh"
  mkdir -p "$WORK/src" && echo 'echo b' > "$WORK/src/b.sh"
  fx_commit_here "Add a.sh and src/b.sh"
}

# hook322_raw <input>: run the hook from $WORK with <input> on stdin, as raw bytes. Sets STATUS; the output is in
# $OUT.
hook322_raw() {
  STATUS=0
  (cd "$WORK" && printf '%s' "$1" | env -u ACCEPTANCE_DIR -u CLAUDE_PROJECT_DIR bash "$HOOK_SH") > "$OUT" 2>&1 \
    || STATUS=$?
}

# call322 <tool> <tool_input as JSON> [cwd]: the JSON that Claude Code sends to a PreToolUse hook for one tool call,
# with <cwd>, or $WORK.
call322() {
  jq -cn --arg t "$1" --argjson i "$2" --arg c "${3:-$WORK}" \
    '{session_id: "s1", transcript_path: "/tmp/t.jsonl", cwd: $c, hook_event_name: "PreToolUse",
      tool_name: $t, tool_input: $i}' || fail "jq: $1 $2"
}

# write322 <file_path> [content]: the tool_input of a Write call.
write322() { jq -cn --arg p "$1" --arg c "${2:-exit 0}" '{file_path: $p, content: $c}'; }

# edit322 <file_path> [old] [new]: the tool_input of an Edit call.
edit322() { jq -cn --arg p "$1" --arg o "${2:-exit 0}" --arg n "${3:-exit 1}" '{file_path: $p, old_string: $o, new_string: $n}'; }

# expect322 <status> <what> <input>: the hook, given <input>, exits <status>.
expect322() {
  hook322_raw "$3"
  [ "$STATUS" = "$1" ] || fail "$2: expected exit $1, got $STATUS. Input:
$3"
}
