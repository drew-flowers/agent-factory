#!/usr/bin/env bash
# #174: .factory/rules/bans.sh is the same file as skills/shape/templates/rules/bans.sh, and the check can run it.
source "$(dirname "$0")/../lib/factory.sh"
rule="$ROOT/.factory/rules/bans.sh"
[ -f "$rule" ] || fail "no .factory/rules/bans.sh"
cmp -s "$rule" "$ROOT/skills/shape/templates/rules/bans.sh" \
  || fail ".factory/rules/bans.sh isn't the same file as skills/shape/templates/rules/bans.sh"
[ -x "$rule" ] || fail ".factory/rules/bans.sh isn't executable, so the check doesn't run it"
exit 0
