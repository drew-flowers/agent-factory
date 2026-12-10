#!/usr/bin/env bash
# #70, #82: Given skills/shape/templates/check.sh, then it names FACTORY_RESULTS and shows both line forms,
# "pass <path>" and "fail <path>" (#70). It says a step that isn't a test writes "fail <step>" when it fails (#82).
source "$(dirname "$0")/../lib/factory.sh"
t="$ROOT/skills/shape/templates/check.sh"
for s in FACTORY_RESULTS "pass <path>" "fail <path>" "fail <step>"; do
  grep -qF "$s" "$t" || fail "the template doesn't contain: $s"
done
exit 0
