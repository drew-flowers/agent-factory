#!/usr/bin/env bash
# #93: Given the repo after the PR, then SPEC.md doesn't exist.
# Given CLAUDE.md, then it doesn't mention SPEC.md. It says the docs are in docs/ and the index is docs/README.md.
# "Says": CLAUDE.md contains "docs/" and "docs/README.md".
source "$(dirname "$0")/../lib/factory.sh"
[ ! -e "$ROOT/SPEC.md" ] || fail "SPEC.md still exists"
! grep -qF "SPEC.md" "$ROOT/CLAUDE.md" || fail "CLAUDE.md mentions SPEC.md"
grep -qF "docs/README.md" "$ROOT/CLAUDE.md" || fail "CLAUDE.md doesn't name docs/README.md"
grep -qF "docs/" <<<"$(grep -vF "docs/README.md" "$ROOT/CLAUDE.md")" \
  || fail "CLAUDE.md doesn't say the docs are in docs/, other than naming the index"
exit 0
