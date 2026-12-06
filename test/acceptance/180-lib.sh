# shellcheck shell=bash
# For the #180 tests: a locked checkout for the test-lock hook, ways to run the hook, and a throwaway checkout for
# .factory/check.sh. Source test/lib/factory.sh first.

# fx180_locked: the clone on branch issue-5-change, with test/acceptance/5.test.sh committed and the lock tag
# acceptance/5.
fx180_locked() {
  fx_repo main on
  fx_locked_checkout 5
}

# hook_json <json> [dir]: run the hook with <json> on stdin, from <dir>, or $WORK. Sets STATUS; the output is in
# $OUT.
hook_json() {
  STATUS=0
  (cd "${2:-$WORK}" && printf '%s' "$1" | env -u ACCEPTANCE_DIR -u CLAUDE_PROJECT_DIR bash "$HOOK_SH") > "$OUT" 2>&1 \
    || STATUS=$?
}

# hook_at <cwd> <tool> <command-or-file-path>: like fx_hook, with <cwd> as the cwd that the input names. The hook
# runs from $WORK.
hook_at() {
  local key=file_path
  if [ "$2" = Bash ] || [ "$2" = PowerShell ]; then key="command"; fi
  hook_json "$(jq -cn --arg t "$2" --arg k "$key" --arg v "$3" --arg c "$1" '{tool_name: $t, tool_input: {($k): $v}, cwd: $c}')"
}

# expect_hook <status> <tool> <command-or-file-path>: the hook, judging the tool call from $WORK, exits <status>.
expect_hook() {
  fx_hook "$2" "$3"
  [ "$STATUS" = "$1" ] || fail "$2: expected exit $1, got $STATUS:
$3"
}

# expect_hook_at <status> <cwd> <tool> <command-or-file-path>: as expect_hook, with <cwd> as the input's cwd.
expect_hook_at() {
  hook_at "$2" "$3" "$4"
  [ "$STATUS" = "$1" ] || fail "$3 with cwd $2: expected exit $1, got $STATUS:
$4"
}

# amend_marker: the marker that lock-tests.sh --amend leaves in the clone for issue 5.
amend_marker() {
  (cd "$WORK" && touch "$(git rev-parse --git-path factory-amend-5)") || fail "can't write the amend marker"
}

# fx180_checkout: $CO, a throwaway checkout for .factory/check.sh with this repo's ste-lint and the passing test
# test/a.test.sh. Sets CHECK, CO and RESULTS.
fx180_checkout() {
  CHECK="$ROOT/.factory/check.sh"
  CO="$FX/checkout"
  RESULTS="$FX/results"
  mkdir -p "$CO/skills/ste/tools" "$CO/test"
  cp "$ROOT/skills/ste/tools/"* "$CO/skills/ste/tools/"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$CO/test/a.test.sh"
}

# run_check180: run the check on $CO from $FX, with FACTORY_RESULTS=$RESULTS. Sets STATUS; the output is in $OUT.
run_check180() {
  STATUS=0
  (cd "$FX" && FACTORY_RESULTS="$RESULTS" bash "$CHECK" "$CO") > "$OUT" 2>&1 || STATUS=$?
}
