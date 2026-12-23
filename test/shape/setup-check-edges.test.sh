#!/usr/bin/env bash
# setup.sh --check and --replace: a folder where a factory file belongs is an error, and KEEP_FILES counts in a
# config whose lines end in CR LF.
source "$(dirname "$0")/../lib/factory.sh"
f=.factory/rules/bans.sh
git init -q "$WORK" || fail "git init"
mkdir -p "$WORK/$f" "$WORK/.factory"

# run <status> <argument>...: setup.sh with these arguments exits with <status>. The output is in $OUT.
run() {
  local want="$1" rc=0
  shift
  bash "$SETUP_SH" "$@" > "$OUT" 2>&1 || rc=$?
  [ "$rc" = "$want" ] || fail "expected exit status $want, got $rc"
}

run 2 --check "$WORK"
expect_output "can't read $f"
run 2 --replace "$WORK" "$f"
expect_output "$f is a folder"
[ -d "$WORK/$f" ] && [ -z "$(ls -A "$WORK/$f")" ] || fail "--replace wrote in the folder"

printf 'KEEP_FILES=%s\r\n' "$f" > "$WORK/.factory/config"
run 1 --check "$WORK"
! grep -qF "$f" "$OUT" || fail "--check lists $f, which KEEP_FILES lists"
run 2 --replace "$WORK" "$f"
expect_output KEEP_FILES
exit 0
