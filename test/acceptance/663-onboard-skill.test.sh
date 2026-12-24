#!/usr/bin/env bash
# #663: /onboard names the line "check FACTORY_ONLY_TESTS" of setup.sh --check, in the list of its lines and in
# the part that fills in the check.
source "$(dirname "$0")/../lib/factory.sh"
skill="$ROOT/skills/onboard/SKILL.md"

# section <heading>: the lines of the skill's section under "## <heading>".
section() {
  sed $'s/\r$//' "$skill" | awk -v h="## $1" '$0 == h { on = 1; next } /^## / { on = 0 } on'
}

section "1. The install" > "$FX/install"
grep -qF 'setup.sh --check' "$FX/install" || fail "1. The install doesn't run setup.sh --check"
grep -qE '^[[:space:]]*- `check FACTORY_ONLY_TESTS`' "$FX/install" \
  || fail "1. The install: the list of lines has no check FACTORY_ONLY_TESTS"

section "2. The check" > "$FX/check"
grep -qF '.factory/check.sh' "$FX/check" || fail "2. The check isn't about .factory/check.sh"
grep -qF '`check FACTORY_ONLY_TESTS`' "$FX/check" || fail "2. The check doesn't name the line check FACTORY_ONLY_TESTS"
exit 0
