#!/usr/bin/env bash
# #179: Each of skills/work-issue/tools/lock-tests.sh, skills/work-issue/tools/ci-wait.sh and
# skills/work-issue/tools/decision.sh is on the list of .factory/rules/comments.sh, and the rule finds nothing in
# this repo.
# On the list: with a comment that no kind allows at each path, the rule reports that path.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
(cd "$FX" && "$RULE" "$ROOT") > "$OUT" 2>&1 || fail "the rule exits non-zero on this repo"
[ ! -s "$OUT" ] || fail "the rule prints something for this repo"
list="$(listed)"
for f in skills/work-issue/tools/lock-tests.sh skills/work-issue/tools/ci-wait.sh skills/work-issue/tools/decision.sh; do
  printf '%s\n' "$list" | grep -qxF -- "$f" || fail "$f isn't on the list of .factory/rules/comments.sh"
done
exit 0
