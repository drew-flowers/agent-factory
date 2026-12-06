#!/usr/bin/env bash
# #180: The test-lock hook reads a .factory/config whose lines end in CR LF, as one saved on Windows has, the same
# as one whose lines end in LF: ACCEPTANCE_DIR has no CR at its end.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
awk '{ printf "%s\r\n", $0 }' "$WORK/.factory/config" > "$FX/config" && mv "$FX/config" "$WORK/.factory/config" \
  || fail "can't write the config"
grep -q $'^ACCEPTANCE_DIR=test/acceptance\r$' "$WORK/.factory/config" || fail "setup: the config has no CR LF line"
expect_hook 2 Write "test/acceptance/5.test.sh"
expect_hook 2 Write "$WORK/test/acceptance/5.test.sh"
expect_hook 2 Bash "rm test/acceptance/5.test.sh"
expect_hook 2 Bash "echo x > test/acceptance/5.test.sh"
exit 0
