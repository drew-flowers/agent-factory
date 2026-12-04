#!/usr/bin/env bash
# #91: Given skills/shape/templates/config, then it describes the 3 settings and their defaults, with each line
# commented out.
# "Commented out": the template has the lines "# DOCS_DIR=docs", "# SPECS_DIR=docs/specs" and
# "# ADRS_DIR=docs/adrs", and no line that sets any of them.
source "$(dirname "$0")/../lib/factory.sh"
t="$ROOT/skills/shape/templates/config"
for line in "# DOCS_DIR=docs" "# SPECS_DIR=docs/specs" "# ADRS_DIR=docs/adrs"; do
  grep -qxF "$line" "$t" || fail "the template has no line: $line"
done
! grep -qE '^[[:space:]]*(DOCS_DIR|SPECS_DIR|ADRS_DIR)=' "$t" || fail "the template sets a docs setting"
exit 0
