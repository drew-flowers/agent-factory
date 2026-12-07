#!/usr/bin/env bash
# #249: Given a new repo, when setup.sh runs, then docs/principles.md is the same as
# skills/shape/templates/principles.md.
# "Docs/principles.md": in the repo that setup.sh was given, whose .factory/config setup.sh writes from its template,
# which sets no DOCS_DIR. "The same": byte for byte.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/249-lib.sh"
[ -s "$TEMPLATE" ] || fail "no skills/shape/templates/principles.md, or it's empty"
fx_new_repo
fx_setup
expect_status 0
[ -f "$WORK/docs/principles.md" ] || fail "setup.sh didn't add docs/principles.md"
cmp -s "$WORK/docs/principles.md" "$TEMPLATE" \
  || fail "docs/principles.md isn't the same as skills/shape/templates/principles.md"
exit 0
