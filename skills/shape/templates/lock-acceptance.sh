#!/usr/bin/env bash
# PreToolUse hook: once an issue's acceptance tests are tagged, block edits to them on that branch.
# This gives instant feedback. merge-gate.sh is the real enforcement, because no hook can read
# every shell command. Fails open, so a broken hook can't stop all work.
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
[ -f .factory/config ] || exit 0
source <(sed 's/\r$//' .factory/config)
branch="$(git branch --show-current 2>/dev/null)"
[[ "$branch" =~ ^issue-([0-9]+) ]] || exit 0
tag="acceptance/${BASH_REMATCH[1]}"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null || exit 0

input="$(cat)"
# Windows paths arrive with escaped backslashes.
flat="$(printf '%s' "$input" | sed -E 's#\\+#/#g')"
block() { echo "Blocked: $1. Tests in $ACCEPTANCE_DIR are locked for this issue ($tag). If a test is wrong, stop and tell the owner." >&2; exit 2; }

case "$flat" in
  *'"tool_name":"Bash"'*|*'"tool_name": "Bash"'*|*'"tool_name":"PowerShell"'*|*'"tool_name": "PowerShell"'*)
    cmd="$(printf '%s' "$flat" | sed -nE 's/.*"command"[[:space:]]*:[[:space:]]*"(.*)$/\1/p' | head -1)"
    case "$cmd" in git\ diff*|git\ log*|git\ show*|git\ status*|cat\ *|ls\ *|Get-Content\ *|Get-ChildItem\ *) exit 0 ;; esac
    case "$cmd" in
      *"$ACCEPTANCE_DIR"*) block "this command touches the locked tests" ;;
      *"git tag"*|*"refs/tags"*) block "this command touches the lock tag" ;;
    esac
    ;;
  *)
    path="$(printf '%s' "$flat" | sed -nE 's/.*"(file_path|notebook_path)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -1)"
    case "$path" in */"$ACCEPTANCE_DIR"/*|"$ACCEPTANCE_DIR"/*) block "this edit targets a locked test" ;; esac
    ;;
esac
exit 0
