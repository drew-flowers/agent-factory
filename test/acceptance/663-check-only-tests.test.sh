#!/usr/bin/env bash
# #663: setup.sh --check prints "check FACTORY_ONLY_TESTS" exactly when .factory/check.sh is there, KEEP_FILES
# doesn't list it, and it doesn't hold the text FACTORY_ONLY_TESTS.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
source "$(dirname "$0")/644-lib.sh"
fresh_project
f="$WORK/.factory/check.sh"
line="check FACTORY_ONLY_TESTS"

# The example: a fresh project whose check the project replaced, with the template's config.
printf '#!/usr/bin/env bash\nmake test\n' > "$f"
! grep -q FACTORY_ONLY_TESTS "$f" || fail "setup: the check holds the text"
cmp -s "$ROOT/skills/shape/templates/config" "$WORK/.factory/config" || fail "setup: not the template's config"
check_says "$line"

# holds <case> <printf format>: a check with these bytes holds the text, so there's no line.
# lacks <case> <printf format>: a check with these bytes doesn't, so there's the line.
# shellcheck disable=SC2059 # the format is the file's bytes.
holds() {
  printf "$2" > "$f"
  LC_ALL=C grep -aqF FACTORY_ONLY_TESTS "$f" || fail "setup: $1 doesn't hold the text"
  (check_says) || fail "$1"
}
# shellcheck disable=SC2059
lacks() {
  printf "$2" > "$f"
  ! LC_ALL=C grep -aqF FACTORY_ONLY_TESTS "$f" || fail "setup: $1 holds the text"
  (check_says "$line") || fail "$1"
}
holds "only in a comment" '#!/bin/sh\n# FACTORY_ONLY_TESTS: the tool runs every test.\nmake test\n'
holds "CRLF lines" '#!/bin/sh\r\n# FACTORY_ONLY_TESTS\r\nmake test\r\n'
lacks "CRLF lines" '#!/bin/sh\r\nmake test\r\n'
holds "no last newline" 'make test\n# FACTORY_ONLY_TESTS'
lacks "no last newline" 'make test'
holds "not UTF-8" '# \377\376 FACTORY_ONLY_TESTS \200\nmake test\n'
lacks "not UTF-8" '# \377\376\200\nmake test\n'
lacks "an empty file" ''

# KEEP_FILES lists the check, which lacks the text.
( printf 'make test\n' > "$f"
  config_add "KEEP_FILES='.factory/check.sh'"
  check_says
) || fail "KEEP_FILES lists the check"

exit 0
