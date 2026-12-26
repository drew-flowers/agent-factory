#!/usr/bin/env bash
# #691: given a folder `other` with a link `link` to ../real/sub, where `other` and `real` are git repos with no
# factory file, when `setup.sh link/..` runs in `other`, then `real` has .factory/config, and `other` has no new file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/644-lib.sh"
fx_new_repo
other="$FX/other" real="$FX/real"
for r in "$other" "$real"; do git init -q "$r" || fail "git init"; done
mkdir "$real/sub"
ln -s ../real/sub "$other/link"
[ "$(cd -P "$other/link/.." && pwd -P)" = "$(cd -P "$real" && pwd -P)" ] || fail "link/.. doesn't name real"
[ ! -e "$other/.factory" ] && [ ! -e "$real/.factory" ] || fail "a repo has a factory file already"
before="$(snapshot "$other")"

rc=0
(cd "$other" && bash "$SETUP_SH" link/..) > "$OUT" 2>&1 || rc=$?
[ "$rc" = 0 ] || fail "expected exit status 0, got $rc"
[ -f "$real/.factory/config" ] || fail "real has no .factory/config"
[ "$(snapshot "$other")" = "$before" ] || fail "other changed"
exit 0
