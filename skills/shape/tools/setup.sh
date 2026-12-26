#!/usr/bin/env bash
# Add the factory to a git repo with a GitHub remote: config, check stub, the bans rule and its empty list, the rules
# for comments and file size and the file that they source, test lock hook, the lock and clean-up workflows, the review
# rubric REVIEW.md, the docs folders, labels. The folder of the specs or of the ADRs gets a .gitkeep only when it holds
# nothing.
# Safe to rerun: it never overwrites existing files. It adds no file that KEEP_FILES in .factory/config lists.
#   setup.sh <repo-dir>
# With --check, it changes nothing, and prints "missing <path>" for each installed file that is missing, "differs
# <path>" for each file of the factory that differs from its template in more than line endings, "setting <NAME>"
# for each setting that the template config names and the project's config doesn't, and "check FACTORY_ONLY_TESTS"
# when .factory/check.sh doesn't hold that text. It skips each file that KEEP_FILES lists. Exit 0: no line. Exit 1: a
# line.
#   setup.sh --check <repo-dir>
# With --replace, it writes one file of the factory again, as in a new project, and prints "replaced <path>". It
# refuses any other path, and a path that KEEP_FILES lists.
#   setup.sh --replace <repo-dir> <path>
# <repo-dir> is a folder of a git repo. It can start with a drive, such as C:/.
# Exit 2: setup.sh can't open the project, --replace can't write the file, or an unknown option. The reason is on
# stderr.
set -eu
unset CDPATH
T="$(cd "$(dirname "$0")/../templates" && pwd)"
source "$T/../tools/labels.sh"
KEEP_FILES=""

# die <reason>...: print the reason on stderr, and exit 2.
die() { echo "setup.sh: $*" >&2; exit 2; }

# The files of the factory, one "<template> <path>" each.
factory_files() {
  cat <<'FILES'
source-files.sh .factory/source-files.sh
rules/bans.sh .factory/rules/bans.sh
rules/comments.sh .factory/rules/comments.sh
rules/file-size.sh .factory/rules/file-size.sh
lock-acceptance.sh .claude/hooks/lock-acceptance.sh
factory-lock.yml .github/workflows/factory-lock.yml
factory-cleanup.yml .github/workflows/factory-cleanup.yml
FILES
}

# The files that belong to the project once they're installed, one "<template> <path>" each, each ended by a NUL,
# because a path can hold a newline, as DOCS_DIR can. Needs DOCS_DIR. A path can start with white space, as DOCS_DIR
# can, which a split at the first space keeps and read's own split drops.
project_files() {
  printf '%s %s\0' \
    config .factory/config \
    check.sh .factory/check.sh \
    bans .factory/bans \
    REVIEW.md REVIEW.md \
    settings.json .claude/settings.json \
    docs-README.md "$DOCS_DIR/README.md" \
    roadmap.md "$DOCS_DIR/roadmap.md"
}

# config_text: print .factory/config without the CR at the end of each line.
config_text() {
  sed $'s/\r$//' .factory/config
}

# clear_settings: unset each setting that load_config sets, so that the config runs without the environment's value.
clear_settings() { unset DOCS_DIR SPECS_DIR ADRS_DIR KEEP_FILES; }

# load_config: set DOCS_DIR, SPECS_DIR, ADRS_DIR and KEEP_FILES from .factory/config or their defaults, and take none
# of them from the environment, because a variable left in a shell mustn't change what setup.sh writes.
load_config() {
  clear_settings
  set +e
  [ ! -e .factory/config ] || eval "$(config_text)"
  set -e
  DOCS_DIR="${DOCS_DIR:-docs}"; SPECS_DIR="${SPECS_DIR:-docs/specs}"; ADRS_DIR="${ADRS_DIR:-docs/adrs}"
  KEEP_FILES="${KEEP_FILES:-}"
}

# kept <path>: KEEP_FILES lists <path>.
kept() {
  local listed found=1
  set -f
  for listed in $KEEP_FILES; do [ "$listed" != "$1" ] || found=0; done
  set +f
  return "$found"
}

# install_file <template> <path>: write <path>, which doesn't exist, from the template, with its mode.
install_file() {
  cp "$T/$1" "$2"
  case "$1" in rules/*) chmod +x "$2" ;; esac
}

# readable <path>: exit 2 unless <path> is a file that can be read.
readable() {
  { [ -f "$1" ] && [ -r "$1" ]; } || die "can't read $1"
}

# differs <template> <path>: <path> differs from the template in more than line endings.
differs() {
  local rc=0
  readable "$2"
  cmp -s <(LC_ALL=C sed $'s/\r$//' "$T/$1") <(LC_ALL=C sed $'s/\r$//' "$2") || rc=$?
  [ "$rc" -le 1 ] || die "can't compare $2"
  [ "$rc" = 1 ]
}

# lacks_text <text> <path>: the file <path>, whatever its bytes, doesn't hold <text>.
lacks_text() {
  local rc=0
  readable "$2"
  LC_ALL=C grep -aqF -- "$1" "$2" || rc=$?
  [ "$rc" -le 1 ] || die "can't read $2"
  [ "$rc" = 1 ]
}

# compare_with_templates: what --check does, in the repo. Exits.
compare_with_templates() {
  local template path line name config="" found=0
  while read -r template path; do
    if kept "$path"; then continue; fi
    if [ ! -e "$path" ]; then echo "missing $path"; found=1
    elif differs "$template" "$path"; then echo "differs $path"; found=1
    fi
  done < <(factory_files)
  while IFS= read -r -d '' line; do
    path="${line#* }"
    if ! kept "$path" && [ ! -e "$path" ]; then echo "missing $path"; found=1; fi
  done < <(project_files)
  if [ -e .factory/config ]; then
    config="$(config_text)"
    while IFS= read -r name; do
      LC_ALL=C grep -aqE "^[[:space:]]*#?[[:space:]]*$name=" <<<"$config" || { echo "setting $name"; found=1; }
    done < <(sed -nE 's/^[[:space:]]*#?[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=.*/\1/p' "$T/config" | awk '!seen[$0]++')
  fi
  path=.factory/check.sh
  if ! kept "$path" && [ -e "$path" ] && lacks_text FACTORY_ONLY_TESTS "$path"; then
    echo "check FACTORY_ONLY_TESTS"; found=1
  fi
  exit "$found"
}

# replace <path>: what --replace does, in the repo. Exits.
replace() {
  local template path found="" new
  while read -r template path; do
    [ "$path" != "$1" ] || found="$template"
  done < <(factory_files)
  [ -n "$found" ] || die "not a file of the factory: '$1'"
  ! kept "$1" || die "KEEP_FILES in .factory/config lists $1"
  [ ! -d "$1" ] || die "$1 is a folder"
  new="$1.new.$$"
  { mkdir -p "${1%/*}" && rm -f "$new" && install_file "$found" "$new" && mv -f "$new" "$1"; } \
    || { rm -f "$new"; die "can't replace $1"; }
  echo "replaced $1"
  exit 0
}

# open_project <repo-dir>: go to the folder that the path names, in a git repo, and load its config, which a shell
# must be able to run. A .factory that isn't a folder that the user can enter hides whether there is a config, so it
# counts as one that can't be read.
# The path reaches cd with "./", "/" or a drive in front, and -P: cd reads more than a path, as "-" is $OLDPWD, a bare
# name can be a variable's (cdable_vars), and ".." after a link leads back to the link's folder. GIT_DIR and
# GIT_WORK_TREE go, because they make git answer for another repo, so that a folder outside git would count as in one.
open_project() {
  local config dir="$1"
  case "$dir" in /* | [A-Za-z]:[/\\]*) ;; *) dir="./$dir" ;; esac
  { [ -n "$1" ] && cd -P -- "$dir" 2>/dev/null; } || die "can't open the folder: '$1'"
  unset GIT_DIR GIT_WORK_TREE
  [ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" = true ] || die "not in a git repo: $1"
  if [ -e .factory ] || [ -L .factory ]; then
    { [ -d .factory ] && [ -x .factory ]; } || die "can't read .factory/config"
  fi
  if [ -e .factory/config ] || [ -L .factory/config ]; then
    config="$(config_text)" || die "can't read .factory/config"
    (clear_settings; eval "$config") >/dev/null || die "a shell can't run .factory/config"
  fi
  load_config >/dev/null
}

case "${1-}" in
  --check)
    [ $# = 2 ] || die "usage: setup.sh --check <repo-dir>"
    open_project "$2"
    compare_with_templates ;;
  --replace)
    [ $# = 3 ] || die "usage: setup.sh --replace <repo-dir> <path>"
    open_project "$2"
    replace "$3" ;;
  -*) die "unknown option: $1" ;;
esac
[ $# -ge 1 ] || die "usage: setup.sh <repo-dir>"
for arg in "${@:2}"; do
  case "$arg" in -*) die "unknown option here: $arg" ;; esac
done

open_project "$1"
mkdir -p .factory/rules .claude/hooks .github/workflows

# put <template> <path>: add the file, unless it exists or KEEP_FILES lists it.
put() {
  if [ -e "$2" ]; then echo "kept $2"
  elif kept "$2"; then echo "skipped $2: KEEP_FILES lists it"
  else install_file "$1" "$2"; echo "added $2"
  fi
}
put config .factory/config
load_config
while read -r template path; do put "$template" "$path"; done < <(factory_files)
mkdir -p "$DOCS_DIR" "$SPECS_DIR" "$ADRS_DIR"
while IFS= read -r -d '' line; do
  path="${line#* }"
  case "$path" in
    .factory/config | .claude/settings.json) ;;
    *) put "${line%% *}" "$path" ;;
  esac
done < <(project_files)

# keep_folder <folder>: add <folder>/.gitkeep when the folder holds nothing, so that git keeps it.
keep_folder() {
  if [ -e "$1/.gitkeep" ]; then echo "kept $1/.gitkeep"
  elif [ "$(ls -A "$1/" && echo .)" = . ]; then : > "$1/.gitkeep"; echo "added $1/.gitkeep"
  fi
}
keep_folder "$SPECS_DIR"
keep_folder "$ADRS_DIR"
if [ -e .claude/settings.json ]; then
  grep -q lock-acceptance .claude/settings.json \
    || echo "WARNING: add the hook from $T/settings.json to .claude/settings.json by hand" >&2
else
  put settings.json .claude/settings.json
fi
grep -qs '^\.factory/' .gitattributes || cat "$T/gitattributes" >> .gitattributes
if ! { [ -f CLAUDE.md ] && grep -q '^## Factory' CLAUDE.md; }; then
  if [ -s CLAUDE.md ]; then
    [ -z "$(tail -c 1 CLAUDE.md)" ] || echo >> CLAUDE.md
    echo >> CLAUDE.md
  fi
  cat "$T/CLAUDE-factory.md" >> CLAUDE.md
fi

# label <name>: create the label, or update it if it exists, with the colour and the description of labels.sh.
label() {
  local color description
  read -r color description <<<"$(label_style "$1")"
  gh api "repos/{owner}/{repo}/labels" -f name="$1" -f color="$color" -f description="$description" >/dev/null 2>&1 \
    || gh api -X PATCH "repos/{owner}/{repo}/labels/$1" -f color="$color" -f description="$description" >/dev/null
}
for name in $(setup_labels); do
  label "$name"
done
echo "labels ready. Next: edit .factory/check.sh, then commit .factory, .claude, .github, REVIEW.md, the docs and CLAUDE.md."
