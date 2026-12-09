#!/usr/bin/env bash
# #16: Given setup.sh runs in a new repo, then the comment lines just above the BASE_BRANCH line in
# .factory/config contain the words "default branch". Any case, and across a line break. The BASE_BRANCH line
# is the setting, commented out or not.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
cfg="$WORK/.factory/config"
[ -f "$cfg" ] || fail "setup.sh made no .factory/config"
n="$(grep -nE '^[[:space:]]*#?[[:space:]]*BASE_BRANCH=' "$cfg" | head -1 | cut -d: -f1)"
[ -n "$n" ] || fail "no BASE_BRANCH line in .factory/config"
# The comment lines straight above it, up to the first line that isn't a comment.
above="$(head -n "$((n - 1))" "$cfg" | awk '{ l[NR] = $0 } END { for (i = NR; i > 0 && l[i] ~ /^[[:space:]]*#/; i--) ; for (i++; i <= NR; i++) print l[i] }')"
[ -n "$above" ] || fail "no comment lines just above the BASE_BRANCH line"
tr '\r\n' '  ' <<<"$above" | sed 's/#/ /g' | grep -qiE '(^|[^[:alnum:]_])default[[:space:]]+branch' \
  || fail "the comments just above BASE_BRANCH don't say default branch: $above"
