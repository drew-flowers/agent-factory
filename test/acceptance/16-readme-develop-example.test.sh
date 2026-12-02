#!/usr/bin/env bash
# #16: README.md contains BASE_BRANCH=develop.
source "$(dirname "$0")/../lib/factory.sh"
[ -f "$ROOT/README.md" ] || fail "no README.md"
grep -qF 'BASE_BRANCH=develop' "$ROOT/README.md" || fail "README.md doesn't contain BASE_BRANCH=develop"
