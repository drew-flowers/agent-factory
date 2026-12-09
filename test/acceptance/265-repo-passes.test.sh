#!/usr/bin/env bash
# #265: Given this repo, when the rule runs, then it prints nothing and exits 0.
# From the checkout's root as `.factory/rules/shipped.sh .`, and from another folder with the checkout's path. Git
# holds the rule as an executable in .factory/rules/, so the check runs it as it runs every rule.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/265-lib.sh"
[ -f "$RULE" ] && [ -x "$RULE" ] || fail "no executable $RULE"
mode="$(git -C "$ROOT" ls-files -s -- .factory/rules/shipped.sh | cut -d' ' -f1)"
[ "$mode" = 100755 ] || fail "git doesn't hold .factory/rules/shipped.sh as an executable: mode '$mode'"

rc=0
(cd "$ROOT" && .factory/rules/shipped.sh .) > "$OUT" 2>&1 || rc=$?
[ "$rc" = 0 ] || fail "the rule exited $rc on this repo, from its root, not 0"
[ ! -s "$OUT" ] || fail "the rule printed something for this repo, from its root"

rc=0
(cd "$FX" && "$RULE" "$ROOT") > "$OUT" 2>&1 || rc=$?
[ "$rc" = 0 ] || fail "the rule exited $rc on this repo, from another folder, not 0"
[ ! -s "$OUT" ] || fail "the rule printed something for this repo, from another folder"
exit 0
