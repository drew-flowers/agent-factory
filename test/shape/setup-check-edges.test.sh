#!/usr/bin/env bash
# setup.sh --check and --replace: a folder where a factory file or the check belongs is an error, KEEP_FILES counts in a config
# whose lines end in CR LF, and they work in no folder but the one that the repo path names.
source "$(dirname "$0")/../lib/factory.sh"
f=.factory/rules/bans.sh
git init -q "$WORK" || fail "git init"
mkdir -p "$WORK/$f" "$WORK/.factory"

# run <status> <argument>...: setup.sh with these arguments exits with <status>. The output is in $OUT. It gets the
# variables of $vars.
vars=()
run() {
  local want="$1" rc=0
  shift
  env ${vars[@]+"${vars[@]}"} bash "$SETUP_SH" "$@" > "$OUT" 2>&1 || rc=$?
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

# The check can't be read, so --check can't tell whether it holds FACTORY_ONLY_TESTS.
mkdir "$WORK/.factory/check.sh"
run 2 --check "$WORK"
expect_output "can't read .factory/check.sh"
rmdir "$WORK/.factory/check.sh"

# Another project, whose file a --replace in the wrong folder would overwrite, and a folder outside git.
other="$FX/other" plain="$FX/plain"
git init -q "$other" || fail "git init"
mkdir -p "$other/.factory/rules" "$plain/sub"
echo "# mine" > "$other/$f"
ln -s "$plain/sub" "$other/link"

# refuses <folder> <repo-path> [NAME=value]...: from <folder>, with these variables, --check and --replace exit 2
# and write nothing.
refuses() {
  local from="$1" repo="$2"
  shift 2
  vars=("$@")
  (cd "$from" && run 2 --check "$repo" && run 2 --replace "$repo" "$f") || fail "the repo path '$repo' $*"
  [ "$(cat "$other/$f")" = "# mine" ] || fail "--replace '$repo' $* wrote in another project"
  [ ! -e "$plain/.factory" ] || fail "--replace '$repo' $* wrote outside git"
}

refuses "$plain" - OLDPWD="$other"
refuses "$plain" HOME BASHOPTS=cdable_vars HOME="$other"
refuses "$other" link/..
refuses "$plain" . GIT_DIR="$other/.git"

# A config that reads a setting before it sets it: load_config takes no setting from the environment, so a shell
# can't run it. The status is 2, not the 1 of a line that --check prints.
unset_first="$FX/unset-first"
git init -q "$unset_first" || fail "git init"
mkdir -p "$unset_first/.factory/rules"
echo "# mine" > "$unset_first/$f"
# shellcheck disable=SC2016 # the config holds these words as they are.
for line in 'KEEP_FILES="$KEEP_FILES README.md"' 'SPECS_DIR=$DOCS_DIR/specs'; do
  echo "$line" > "$unset_first/.factory/config"
  vars=(KEEP_FILES=README.md DOCS_DIR=docs)
  run 2 --check "$unset_first"
  expect_output "a shell can't run .factory/config"
  run 2 --replace "$unset_first" "$f"
  [ "$(cat "$unset_first/$f")" = "# mine" ] || fail "--replace wrote with the config $line"
done
exit 0
