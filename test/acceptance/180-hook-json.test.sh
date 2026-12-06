#!/usr/bin/env bash
# #180: The command that the test-lock hook judges is the JSON string after the input's first "command" key.
# - A "command" that is a value, not a key, doesn't count.
# - "command" at the end of a key's text, after an escaped quote, isn't the key "command".
# - A later "command" key doesn't count.
# - White space may come around the colon.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
rm_t='rm test/acceptance/5.test.sh'
c="$(jq -n --arg c "$WORK" '$c')"
# case_ <status> <tool_input as JSON>
case_() {
  hook_json "{\"tool_name\":\"Bash\",\"tool_input\":$2,\"cwd\":$c}"
  [ "$STATUS" = "$1" ] || fail "tool_input $2: expected exit $1, got $STATUS"
}
case_ 2 "{\"description\":\"command\",\"command\":\"$rm_t\"}"
case_ 2 "{\"description\":\"command\" ,\"command\":\"$rm_t\"}"
case_ 0 "{\"note \\\"command\":\"$rm_t\",\"command\":\"ls\"}"
case_ 2 "{\"command\":\"$rm_t\",\"more\":{\"command\":\"ls\"}}"
case_ 0 "{\"command\":\"ls\",\"more\":{\"command\":\"$rm_t\"}}"
case_ 2 "{\"command\" : \"$rm_t\"}"
case_ 2 "{\"command\"
:
\"$rm_t\"}"
exit 0
