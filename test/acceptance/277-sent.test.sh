#!/usr/bin/env bash
# #277: claude receives the file's text and the standards, and runs with no tools, with no session persistence
# and with a system prompt that audit.sh gives.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md '# A skill' '' 'Run the check before you push.' 'Report each failure to the owner.'
fx_answer none
audit_run skill.md
expect_status 0
claude_got "$CO/skill.md"
STANDARDS="$ROOT/skills/audit/standards.md"
[ -s "$STANDARDS" ] || fail "no standards at $STANDARDS"
claude_got "$STANDARDS"
claude_has_arg -p
claude_has_arg --no-session-persistence
tools="$(claude_arg_after --tools)" || fail "claude had no --tools argument"
[ -z "$tools" ] || fail "claude's tools aren't none: --tools '$tools'"
prompt="$(claude_arg_after --system-prompt)" || fail "claude had no --system-prompt argument"
[ -n "$(printf '%s' "$prompt" | tr -d '[:space:]')" ] || fail "claude's system prompt is empty"
exit 0
