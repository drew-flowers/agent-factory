#!/usr/bin/env bash
# #179: lock-tests.sh reads .factory/config as macOS's bash 3.2 and BSD sed can:
# - no process substitution read by source or ., which reads nothing on bash 3.2: eval "$(...)" instead.
# - no sed whose script holds \r or \n outside $'...': BSD sed reads \r as r.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/178-lib.sh"
c="$(code "$LOCK_SH")"
bad="$(grep -E '(^[0-9]+:|[^[:alnum:]_])(source|\.)[[:space:]]+<\(' <<<"$c" || true)"
[ -z "$bad" ] || fail "lock-tests.sh sources a process substitution: $bad"
bad="$(grep -E '(^[0-9]+:|[^[:alnum:]_.-])sed([[:space:]]+-[[:alnum:]]+)*[[:space:]]+["'"'"'][^"'"'"']*\\[rn]' <<<"$c" || true)"
[ -z "$bad" ] || fail "lock-tests.sh runs sed with \\r or \\n outside \$'...': $bad"
exit 0
