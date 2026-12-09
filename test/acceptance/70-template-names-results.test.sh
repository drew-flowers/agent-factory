#!/usr/bin/env bash
# #70: Given skills/shape/templates/check.sh, then it names FACTORY_RESULTS and shows both line forms,
# "pass <path>" and "fail <path>".
source "$(dirname "$0")/../lib/factory.sh"
t="$ROOT/skills/shape/templates/check.sh"
for s in FACTORY_RESULTS "pass <path>" "fail <path>"; do
  grep -qF "$s" "$t" || fail "the template doesn't contain: $s"
done
exit 0
