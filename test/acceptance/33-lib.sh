# shellcheck shell=bash
# For the tests of the test-lock hook (#33): a table of tool calls, and the exit that the hook gives each. Source
# test/lib/factory.sh first.
# A row is one tool call, as Claude Code sends it: Bash and PowerShell get a command, and any other tool gets a
# file_path. The input names a cwd, $WORK unless the row says otherwise, and the hook runs from a folder, $WORK
# unless the row says otherwise. ACCEPTANCE_DIR is unset, so the hook reads it only from the checkout's
# .factory/config. CLAUDE_PROJECT_DIR is unset unless the row sets it.

HOOK_ROWS=()

# row <exit> <tool> <command-or-file-path> [cwd] [from] [CLAUDE_PROJECT_DIR]: add a row whose hook run must exit
# <exit>. A cwd of "-" leaves the cwd out of the input.
row() { HOOK_ROWS+=("$1" "$2" "$3" "${4-$WORK}" "${5:-$WORK}" "${6-}"); }

# run_rows: run the hook once for each row added since the last run_rows, in order, and fail at the first row whose
# exit differs from the row's. The output of the last run is in $OUT.
run_rows() {
  local inputs json i=0 st want tool value cwd from project
  [ ${#HOOK_ROWS[@]} -gt 0 ] || fail "no rows to run"
  inputs="$(printf '%s\0' "${HOOK_ROWS[@]}" | python3 -c '
import json, sys
f = sys.stdin.buffer.read().decode("utf-8").split("\0")[:-1]
for i in range(0, len(f), 6):
    tool, value, cwd = f[i + 1], f[i + 2], f[i + 3]
    key = "command" if tool in ("Bash", "PowerShell") else "file_path"
    call = {"tool_name": tool, "tool_input": {key: value}}
    if cwd != "-":
        call["cwd"] = cwd
    print(json.dumps(call, ensure_ascii=False, separators=(",", ":")))
')" || fail "can't write the hook's inputs"
  while IFS= read -r json; do
    want="${HOOK_ROWS[i]}" tool="${HOOK_ROWS[i + 1]}" value="${HOOK_ROWS[i + 2]}" cwd="${HOOK_ROWS[i + 3]}"
    from="${HOOK_ROWS[i + 4]}" project="${HOOK_ROWS[i + 5]}"
    st=0
    (cd "$from" && unset ACCEPTANCE_DIR CLAUDE_PROJECT_DIR && if [ -n "$project" ]; then export CLAUDE_PROJECT_DIR="$project"; fi \
      && bash "$HOOK_SH" <<<"$json") > "$OUT" 2>&1 || st=$?
    [ "$st" = "$want" ] || fail "$tool, cwd $cwd, run from $from${project:+, CLAUDE_PROJECT_DIR $project}: expected exit $want, got $st:
$value"
    i=$((i + 6))
  done <<<"$inputs"
  [ "$i" = ${#HOOK_ROWS[@]} ] || fail "ran $((i / 6)) of $((${#HOOK_ROWS[@]} / 6)) rows"
  HOOK_ROWS=()
}
