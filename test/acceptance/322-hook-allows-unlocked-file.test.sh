#!/usr/bin/env bash
# #322: Given an issue branch whose tests are locked, when the Write tool or the Edit tool targets a file that no lock
# holds, then the hook allows the call. This includes a call whose content names a locked test.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/322-lib.sh"
fx322_locked
locked="test/acceptance/5.test.sh"
body="rm $locked
\"file_path\": \"$locked\"
{\"tool_name\": \"Write\", \"tool_input\": {\"file_path\": \"$WORK/$locked\"}}"

for path in a.sh "$WORK/a.sh" "$WORK/src/b.sh" "$WORK/src/new.sh" "$WORK/test/acceptance-old/5.test.sh" \
  "$WORK/test/acceptance.md" "$WORK/test/acceptance/../../a.sh" "$WORK/my dir/a.sh" "$WORK/é.sh" \
  "$(printf '%s' "$WORK/src/b.sh" | tr / '\\')"; do
  expect322 0 "Write on $path" "$(call322 Write "$(write322 "$path")")"
  expect322 0 "Edit on $path" "$(call322 Edit "$(edit322 "$path")")"
done

# A file outside the checkout, whose path holds test/acceptance/, in another repository or in no repository.
other="$FX/other"
git init -q "$other" && mkdir -p "$other/test/acceptance"
for path in "$other/test/acceptance/new.test.sh" "$other/test/acceptance/5.test.sh" "/elsewhere/test/acceptance/5.test.sh" \
  "../other/test/acceptance/5.test.sh"; do
  expect322 0 "Write on $path" "$(call322 Write "$(write322 "$path")")"
  expect322 0 "Edit on $path" "$(call322 Edit "$(edit322 "$path")")"
done

expect322 0 "Write on a.sh, with content that names the locked test" "$(call322 Write "$(write322 "$WORK/a.sh" "$body")")"
expect322 0 "Edit on a.sh, with strings that name the locked test" \
  "$(call322 Edit "$(edit322 "$WORK/a.sh" "$body" "$body")")"
# The file path after the content.
input="$(call322 Write "$(jq -cn --arg c "$body" --arg p "$WORK/a.sh" '{content: $c, file_path: $p}')")"
expect322 0 "Write on a.sh, file_path after content" "$input"
exit 0
