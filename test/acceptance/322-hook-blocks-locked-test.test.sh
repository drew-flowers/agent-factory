#!/usr/bin/env bash
# #322: Given an issue branch whose tests are locked, when the Write tool or the Edit tool targets a locked test, then
# the hook blocks the call, and its message names the locked file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/322-lib.sh"
fx322_locked
locked="test/acceptance/5.test.sh"
win="$(printf '%s' "$WORK/$locked" | tr / '\\')"

check() {
  local tool="$1" path="$2" cwd="${3:-$WORK}" input
  if [ "$tool" = Write ]; then input="$(call322 Write "$(write322 "$path")" "$cwd")"
  else input="$(call322 Edit "$(edit322 "$path")" "$cwd")"; fi
  expect322 2 "$tool on $path, cwd $cwd" "$input"
  grep -qF "$locked" "$OUT" || fail "$tool on $path: the message doesn't name $locked"
}

for tool in Write Edit; do
  check "$tool" "$WORK/$locked"
  check "$tool" "$locked"
  check "$tool" "$win"
  check "$tool" "$WORK/src/../$locked"
  check "$tool" "$WORK/test/./acceptance//5.test.sh"
  # A path relative to a cwd in a subfolder of the checkout.
  check "$tool" "acceptance/5.test.sh" "$WORK/test"
  # A relative path that leaves the checkout and comes back to it.
  check "$tool" "../$(basename "$WORK")/$locked"
  check "$tool" "../../$(basename "$WORK")/$locked" "$WORK/src"
done

# The JSON may escape a slash.
input="$(call322 Write "$(write322 "$WORK/$locked")" | sed 's#/#\\/#g')"
expect322 2 "Write with escaped slashes" "$input"
grep -qF "$locked" "$OUT" || fail "Write with escaped slashes: the message doesn't name $locked"
exit 0
