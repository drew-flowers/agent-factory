#!/usr/bin/env bash
# #97: Given skills/shape/templates/factory-cleanup.yml and .github/workflows/factory-cleanup.yml, then both are the
# same file.
source "$(dirname "$0")/../lib/factory.sh"
[ -f "$ROOT/skills/shape/templates/factory-cleanup.yml" ] || fail "no template factory-cleanup.yml"
cmp -s "$ROOT/skills/shape/templates/factory-cleanup.yml" "$ROOT/.github/workflows/factory-cleanup.yml" \
  || fail ".github/workflows/factory-cleanup.yml isn't the same file as the template"
exit 0
