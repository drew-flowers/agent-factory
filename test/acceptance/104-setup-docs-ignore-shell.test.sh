#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #104: Given a repo with no .factory/config and a shell folder, when setup.sh runs, then it writes
# docs/README.md, docs/roadmap.md, docs/specs/.gitkeep and docs/adrs/.gitkeep in the repo. It writes nothing in
# the shell folder.
# "A shell folder" is a folder outside the repo. The shell sets DOCS_DIR, SPECS_DIR and ADRS_DIR to it before
# setup.sh runs. Cases: an empty folder that exists, given as an absolute path; a path that doesn't exist yet,
# which setup.sh mustn't create; and a relative path that leads out of the repo.
source "$(dirname "$0")/../lib/factory.sh"
# case_ <name> <shell folder as the shell gives it> <the same folder, relative to $FX> <create it first: yes|no>
case_() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_new_repo
    shell="$FX/$3"
    [ "$4" = no ] || mkdir -p "$shell"
    [ ! -e "$WORK/.factory/config" ] || fail "the repo has a .factory/config before setup.sh runs"
    export DOCS_DIR="$2" SPECS_DIR="$2" ADRS_DIR="$2"
    fx_setup
    expect_status 0
    for f in docs/README.md docs/roadmap.md docs/specs/.gitkeep docs/adrs/.gitkeep; do
      [ -f "$WORK/$f" ] || fail "setup.sh didn't write $f in the repo"
    done
    if [ "$4" = no ]; then
      [ ! -e "$shell" ] || fail "setup.sh wrote in the shell folder: $(cd "$shell" && find . | sort)"
    else
      [ -z "$(cd "$shell" && find . -mindepth 1)" ] \
        || fail "setup.sh wrote in the shell folder: $(cd "$shell" && find . -mindepth 1 | sort)"
    fi
  ) || { echo "case: $1" >&2; exit 1; }
}
case_ "existing folder" "$FX/shell" shell yes
case_ "missing folder" "$FX/not-yet" not-yet no
# setup.sh works in the repo, $FX/work, so ../shell is $FX/shell.
case_ "relative path out of the repo" ../shell shell yes
exit 0
