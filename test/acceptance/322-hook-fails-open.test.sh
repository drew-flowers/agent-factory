#!/usr/bin/env bash
# #322: Given input that isn't JSON, or a checkout with no locks, then the hook allows the call.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/322-lib.sh"
fx322_locked
locked="test/acceptance/5.test.sh"
good="$(call322 Write "$(write322 "$WORK/$locked")")"
# A sanity check: the same branch blocks this call, so each case below fails if the hook reads it as this call.
expect322 2 "the JSON call" "$good"

for input in "" "   " "not json" "Write $WORK/$locked" "$(printf '\377\376\375')" \
  "\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$WORK/$locked\"},\"cwd\":\"$WORK\"" \
  "${good%?}" "${good%??}" "$good," \
  "tool_name: Write
tool_input:
  file_path: $WORK/$locked
cwd: $WORK"; do
  expect322 0 "input that isn't JSON" "$input"
done

# A raw NUL and other raw control characters in the JSON make it invalid.
expect322 0 "a raw control character" "{$(printf '\001')${good#?}"
ff="$(printf '\377')"
expect322 0 "bytes that aren't UTF-8" "${good/\"s1\"/\"s1$ff\"}"
expect322 0 "a raw escape character" "${good%?}$(printf '\033')}"
STATUS=0
{ printf '{"tool_name":"Write",'; printf '\000'; printf '"tool_input":{"file_path":"%s"},"cwd":"%s"}' "$WORK/$locked" "$WORK"; } \
  | (cd "$WORK" && env -u ACCEPTANCE_DIR -u CLAUDE_PROJECT_DIR bash "$HOOK_SH") > "$OUT" 2>&1 || STATUS=$?
[ "$STATUS" = 0 ] || fail "a raw NUL in the JSON: expected exit 0, got $STATUS"

# Input whose brackets balance, but that isn't JSON.
w="$(call322 Write "$(write322 "$WORK/$locked")")"
body="${w#\{}"; body="${body%\}}"
tin="\"tool_input\":{\"file_path\":\"$WORK/$locked\"}"
for input in "{$body,}" "{$body bogus}" "{$body,\"x\":tru}" "{$body,\"x\":\"\\q\"}" "{$body,\"x\":01}" \
  "{$body,\"x\":1.}" "{$body,\"x\":nan}" "{$body,\"x\":\"\\u12\"}" "{$body,\"x\":[1,]}" "{$body,\"x\"}" \
  "{\"tool_name\":\"Write\" $tin \"cwd\":\"$WORK\"}" \
  "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$WORK/$locked\"],\"cwd\":\"$WORK\"}" \
  "{tool_name:\"Write\",$tin,\"cwd\":\"$WORK\"}" "{'tool_name':'Write',$tin,\"cwd\":\"$WORK\"}" "$w$w" "$w 1"; do
  expect322 0 "input that isn't JSON" "$input"
done

# JSON that isn't an object.
expect322 0 "a JSON array" "[$good]"
expect322 0 "a JSON string" "$(jq -cn --arg s "$good" '$s')"

# A checkout with no locks: the issue branch before its lock tag.
g tag -d acceptance/5
expect322 0 "Write on the test, with no lock tag" "$good"
expect322 0 "Edit on the test, with no lock tag" "$(call322 Edit "$(edit322 "$WORK/$locked")")"
# Another issue's lock doesn't lock this branch.
g tag -a acceptance/6 -m acceptance/6
g tag -a acceptance/50 -m acceptance/50
expect322 0 "Write on the test, with only other issues' locks" "$good"
exit 0
