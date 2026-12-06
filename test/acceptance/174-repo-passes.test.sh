#!/usr/bin/env bash
# #174: The check passes on this repo: this repo has bans in .factory/bans, and its bans.sh finds none of them in
# this repo's tracked files. The rest of the check is the check's own run of every step.
source "$(dirname "$0")/../lib/factory.sh"
[ -s "$ROOT/.factory/bans" ] || fail "this repo has no .factory/bans"
grep -q '^ban:' "$ROOT/.factory/bans" || fail "this repo's .factory/bans has no ban: line"
rc=0
"$ROOT/.factory/rules/bans.sh" "$ROOT" > "$OUT" 2>&1 || rc=$?
[ "$rc" = 0 ] || fail "bans.sh exited $rc on this repo, not 0"
[ ! -s "$OUT" ] || fail "bans.sh printed something for this repo"
exit 0
