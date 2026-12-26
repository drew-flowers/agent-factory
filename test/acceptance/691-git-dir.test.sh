#!/usr/bin/env bash
# #691: given the git repo b, a folder `plain` outside any git repo, and GIT_DIR set to the git folder of b, when
# `setup.sh plain` runs, then it exits 2, prints a reason on standard error, and adds no file to `plain` or to b.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/644-lib.sh"
fx_new_repo
b="$FX/b" plain="$FX/plain"
git init -q "$b" || fail "git init"
mkdir "$plain"
! git -C "$plain" rev-parse --git-dir >/dev/null 2>&1 || fail "plain is in a git repo"
before_b="$(snapshot "$b")"; before_plain="$(snapshot "$plain")"

rc=0
(cd "$FX" && GIT_DIR="$b/.git" bash "$SETUP_SH" plain) > "$OUT.stdout" 2> "$OUT.stderr" || rc=$?
cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
[ "$rc" = 2 ] || fail "expected exit status 2, got $rc"
[ -s "$OUT.stderr" ] || fail "nothing on stderr"
[ "$(snapshot "$plain")" = "$before_plain" ] || fail "setup.sh added to plain"
[ "$(snapshot "$b")" = "$before_b" ] || fail "setup.sh added to b"
exit 0
