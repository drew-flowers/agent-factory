#!/usr/bin/env bash
# #180: A script that sources a file whose path shellcheck can't follow (SC1090), such as a path in a variable,
# doesn't fail .factory/check.sh's shellcheck step.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_checkout
printf '%s\n' '#!/usr/bin/env bash' 'config="${1:?}"' '. "$config"' > "$CO/sources.sh"
command -v shellcheck >/dev/null || fail "shellcheck isn't installed"
shellcheck -S warning "$CO/sources.sh" > /dev/null 2>&1 \
  && fail "setup: shellcheck has no warning for the script, so the case proves nothing"
run_check180
expect_status 0
! grep -qxF "fail shellcheck" "$RESULTS" || fail "the shellcheck step failed:
$(cat "$OUT")"
exit 0
