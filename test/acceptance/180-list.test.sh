#!/usr/bin/env bash
# #180: Each of .claude/hooks/lock-acceptance.sh, skills/shape/templates/lock-acceptance.sh,
# skills/shape/tools/setup.sh, skills/lab/tools/setup.sh, .factory/check.sh and skills/shape/templates/check.sh is
# on the list of .factory/rules/comments.sh, and the rule finds nothing in this repo.
# On the list: with a comment that no kind allows at each path, the rule reports that path.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
(cd "$FX" && "$RULE" "$ROOT") > "$OUT" 2>&1 || fail "the rule exits non-zero on this repo"
[ ! -s "$OUT" ] || fail "the rule prints something for this repo"
list="$(listed)"
for f in .claude/hooks/lock-acceptance.sh skills/shape/templates/lock-acceptance.sh skills/shape/tools/setup.sh \
  skills/lab/tools/setup.sh .factory/check.sh skills/shape/templates/check.sh; do
  printf '%s\n' "$list" | grep -qxF -- "$f" || fail "$f isn't on the list of .factory/rules/comments.sh"
done
exit 0
