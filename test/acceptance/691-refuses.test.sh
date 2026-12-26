#!/usr/bin/env bash
# #691: with no option, setup.sh exits 2, prints a reason on standard error, changes no file and calls no gh for no
# path, an empty path, a path to nothing, a path to a file, a folder that the user can't enter, a folder outside any
# git repo, the .git folder of a repo, a bare repo, a repo whose .factory/config can't be read, and a repo whose
# .factory/config a shell can't run.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/644-lib.sh"
mkdir "$FX/nogh" "$FX/fixtures"
printf '#!/bin/sh\necho "$*" >> "%s"\n' "$FX/gh-calls" > "$FX/nogh/gh"
chmod +x "$FX/nogh/gh"
# $d holds each fixture, and $d/repo is the folder that each run is in, unless the case says otherwise.
d="$FX/fixtures"
repo() { git init -q "$@" || fail "git init $*"; }
repo "$d/repo"
repo --bare "$d/bare.git"
mkdir "$d/plain" "$d/locked"
echo "a file" > "$d/file"
# A repo that the user can't enter, so that only the lock on the folder refuses it.
repo "$d/locked"
# Configs that can't be read: a folder, a link to nothing and a file with no read permission.
for r in conf-dir conf-link conf-mode conf-syntax conf-false; do repo "$d/$r"; mkdir "$d/$r/.factory"; done
mkdir "$d/conf-dir/.factory/config"
ln -s nowhere "$d/conf-link/.factory/config"
echo "AUTO_MERGE=off" > "$d/conf-mode/.factory/config"
chmod 000 "$d/conf-mode/.factory/config" "$d/locked"
trap 'chmod -R u+rwx "$FX"; rm -rf "$FX"' EXIT
echo "if then" > "$d/conf-syntax/.factory/config"
echo "false" > "$d/conf-false/.factory/config"

# root enters each folder and reads each file, so under root the runs drop the two rights that let it.
as_user=()
if [ -r "$d/conf-mode/.factory/config" ]; then
  as_user=(setpriv "--bounding-set=-dac_override,-dac_read_search" --inh-caps=-all)
fi
! ${as_user[@]+"${as_user[@]}"} bash -c 'cd "$1"' _ "$d/locked" 2>/dev/null || fail "the user can enter locked"
! ${as_user[@]+"${as_user[@]}"} bash -c ': < "$1"' _ "$d/conf-mode/.factory/config" 2>/dev/null \
  || fail "the user can read the config of conf-mode"

# all: every fixture's files. The locked folder and the unreadable config show by their modes.
all() { snapshot "$d" 2>/dev/null; }

# refuses [argument]...: setup.sh with these arguments, run in $d/repo, is refused.
refuses() {
  local before
  before="$(all)"
  rc=0
  (cd "$d/repo" && PATH="$FX/nogh:$PATH" ${as_user[@]+"${as_user[@]}"} bash "$SETUP_SH" "$@") \
    > "$OUT.stdout" 2> "$OUT.stderr" || rc=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
  [ "$rc" = 2 ] || fail "expected exit status 2, got $rc for: $*"
  [ -s "$OUT.stderr" ] || fail "nothing on stderr for: $*"
  [ "$(all)" = "$before" ] || fail "setup.sh changed a file for: $*"
  no_gh
}

refuses
refuses ""
for path in "$d/nothing" "$d/file" "$d/locked" "$d/plain" "$d/repo/.git" "$d/bare.git" \
  "$d/conf-dir" "$d/conf-link" "$d/conf-mode" "$d/conf-syntax" "$d/conf-false"; do
  ( refuses "$path" ) || { echo "the path $path" >&2; exit 1; }
done
exit 0
