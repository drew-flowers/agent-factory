#!/usr/bin/env bash
# #266: Given this repo's .claude/settings.json, then its hook stays as it is: the hooks key holds the one PreToolUse
# hook that runs lock-acceptance.sh, as it did before the plugin's keys were added. Formatting and the order of keys
# may change; the value may not.
source "$(dirname "$0")/../lib/factory.sh"
settings="$ROOT/.claude/settings.json"
[ -f "$settings" ] || fail "no .claude/settings.json"
python3 - "$settings" <<'EOF' || fail "the hooks in .claude/settings.json changed"
import json, sys

expected = {
    "PreToolUse": [
        {
            "matcher": "Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell",
            "hooks": [
                {
                    "type": "command",
                    "command": "bash \"${CLAUDE_PROJECT_DIR}/.claude/hooks/lock-acceptance.sh\"",
                }
            ],
        }
    ]
}
try:
    with open(sys.argv[1], encoding="utf-8") as f:
        settings = json.load(f)
except (OSError, ValueError) as e:
    sys.exit(f"can't read .claude/settings.json as JSON: {e}")
if not isinstance(settings, dict):
    sys.exit(".claude/settings.json isn't a JSON object")
if settings.get("hooks") != expected:
    sys.exit(f"hooks: {json.dumps(settings.get('hooks'))}")
EOF
exit 0
