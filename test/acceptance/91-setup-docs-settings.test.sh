#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #91, #104: setup.sh takes the docs folders from the repo's .factory/config, and from nothing else. Each case
# starts from the same new repo.
# #91: Given a config that sets the 3 settings to other paths, then setup.sh creates the files under those paths,
# and nothing under docs/. The repo has a .factory/config before setup.sh runs, from the template with
# DOCS_DIR=design, SPECS_DIR=design/the specs (a space in the name) and ADRS_DIR=decisions. A second case sets only
# DOCS_DIR, so SPECS_DIR and ADRS_DIR keep their defaults.
# #104: Given a repo with no .factory/config and a shell folder, when setup.sh runs, then it writes docs/README.md,
# docs/roadmap.md, docs/specs/.gitkeep and docs/adrs/.gitkeep in the repo. It writes nothing in the shell folder.
# "A shell folder" is a folder outside the repo. The shell sets DOCS_DIR, SPECS_DIR and ADRS_DIR to it before
# setup.sh runs. Cases: an empty folder that exists, given as an absolute path; a path that doesn't exist yet,
# which setup.sh mustn't create; and a relative path that leads out of the repo.
# #104: Given a .factory/config that sets DOCS_DIR=documentation, and a shell folder, when setup.sh runs, then it
# writes documentation/README.md and documentation/roadmap.md. It writes nothing in the shell folder. The config
# comes from the template, so it sets only DOCS_DIR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
T="$ROOT/skills/shape/templates"
setup_new

( fx_restore new
  mkdir -p "$WORK/.factory"
  { cat "$T/config"; printf '%s\n' "DOCS_DIR=design" "SPECS_DIR='design/the specs'" "ADRS_DIR=decisions"; } \
    > "$WORK/.factory/config"
  setup_run
  expect_status 0
  for f in design/README.md design/roadmap.md "design/the specs/.gitkeep" decisions/.gitkeep; do
    [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"
  done
  [ ! -e "$WORK/docs" ] || fail "setup.sh created docs/: $(cd "$WORK" && find docs)"
) || { echo "with all 3 settings" >&2; exit 1; }
( fx_restore new
  mkdir -p "$WORK/.factory"
  { cat "$T/config"; echo "DOCS_DIR=design"; } > "$WORK/.factory/config"
  setup_run
  expect_status 0
  for f in design/README.md design/roadmap.md docs/specs/.gitkeep docs/adrs/.gitkeep; do
    [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"
  done
  [ ! -e "$WORK/docs/README.md" ] || fail "setup.sh created docs/README.md"
) || { echo "with DOCS_DIR only" >&2; exit 1; }

# shell_case <name> <shell folder as the shell gives it> <the same folder, relative to $FX> <create it first: yes|no>
shell_case() {
  ( fx_restore new
    shell="$FX/$3"
    [ "$4" = no ] || mkdir -p "$shell"
    [ ! -e "$WORK/.factory/config" ] || fail "the repo has a .factory/config before setup.sh runs"
    setup_run DOCS_DIR="$2" SPECS_DIR="$2" ADRS_DIR="$2"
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
shell_case "existing folder" "$FX/shell" shell yes
shell_case "missing folder" "$FX/not-yet" not-yet no
# setup.sh works in the repo, $FX/work, so ../shell is $FX/shell.
shell_case "relative path out of the repo" ../shell shell yes

( fx_restore new
  mkdir -p "$WORK/.factory" "$FX/shell"
  { cat "$T/config"; echo "DOCS_DIR=documentation"; } > "$WORK/.factory/config"
  setup_run DOCS_DIR="$FX/shell" SPECS_DIR="$FX/shell" ADRS_DIR="$FX/shell"
  expect_status 0
  for f in documentation/README.md documentation/roadmap.md; do
    [ -f "$WORK/$f" ] || fail "setup.sh didn't write $f"
  done
  [ -z "$(cd "$FX/shell" && find . -mindepth 1)" ] \
    || fail "setup.sh wrote in the shell folder: $(cd "$FX/shell" && find . -mindepth 1 | sort)"
) || { echo "case: a config that sets DOCS_DIR, and a shell folder" >&2; exit 1; }
exit 0
