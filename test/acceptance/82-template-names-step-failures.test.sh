#!/usr/bin/env bash
# #82: Given skills/shape/templates/check.sh, then it says a step that isn't a test writes "fail <step>" when it
# fails.
source "$(dirname "$0")/../lib/factory.sh"
t="$ROOT/skills/shape/templates/check.sh"
grep -qF "fail <step>" "$t" || fail "the template doesn't contain: fail <step>"
exit 0
