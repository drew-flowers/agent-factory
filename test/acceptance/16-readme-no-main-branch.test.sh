#!/usr/bin/env bash
# #16: README.md doesn't contain the words "main branch". Any case, and across a line break.
source "$(dirname "$0")/../lib/factory.sh"
[ -f "$ROOT/README.md" ] || fail "no README.md"
if tr '\r\n' '  ' < "$ROOT/README.md" | grep -qiE '(^|[^[:alnum:]_])main[[:space:]]+branch'; then
  fail "README.md contains the words main branch: $(grep -niE 'main([[:space:]]+branch|$)' "$ROOT/README.md")"
fi
