#!/usr/bin/env bash
# #322: Given a project after setup.sh, then .claude/hooks/lock-acceptance.sh is byte for byte the same as
# skills/shape/templates/lock-acceptance.sh.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
[ "$STATUS" = 0 ] || fail "setup.sh: expected exit 0, got $STATUS"
installed="$WORK/.claude/hooks/lock-acceptance.sh"
[ -f "$installed" ] || fail "setup.sh didn't install .claude/hooks/lock-acceptance.sh"
cmp "$ROOT/skills/shape/templates/lock-acceptance.sh" "$installed" > "$OUT" 2>&1 \
  || fail "the installed hook differs from skills/shape/templates/lock-acceptance.sh"
cmp "$ROOT/skills/shape/templates/lock-acceptance.sh" "$ROOT/.claude/hooks/lock-acceptance.sh" > "$OUT" 2>&1 \
  || fail "this repo's .claude/hooks/lock-acceptance.sh differs from skills/shape/templates/lock-acceptance.sh"
exit 0
