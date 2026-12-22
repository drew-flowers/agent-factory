#!/usr/bin/env bash
# A rule: report each source file that is too long. It reads two settings in .factory/config:
#   SOURCE_FILES    a grep -E regex for the tracked files that are source files, from the checkout's root
#   MAX_FILE_LINES  the most lines of a source file, a whole number of 1 or more. Unset or empty: the rule is off.
# A last line with no newline counts. A newline in a file's name is a space to SOURCE_FILES.
# Prints "<file>:<line>: <what's wrong>: <what to do instead>" for each file, where <line> is the first line over
# the limit. Exits 0 when it finds nothing, 1 when it finds something, and 2 when a setting is wrong or it can't
# read a file.
# Runs on macOS's bash 3.2.
#   file-size.sh <checkout>
set -u
cd "${1:?usage: file-size.sh <checkout>}" || exit 2
export LC_ALL=C
config=.factory/config
[ -e "$config" ] || exit 0
[ -f "$config" ] && [ -r "$config" ] || { echo "$config: can't read it" >&2; exit 2; }
unset SOURCE_FILES MAX_FILE_LINES
set +u
eval "$(sed $'s/\r$//' "$config")" || { echo "$config: the shell can't read it" >&2; exit 2; }
set -u
[ -n "${MAX_FILE_LINES:-}" ] || exit 0

# valid <setting> <regex>: exit 2, naming the setting, unless grep -E can read the regex. grep exits 2 when it
# can't.
valid() {
  printf '' | grep -E -e "$2" >/dev/null 2>&1
  [ $? -ne 2 ] || { echo "$config: grep -E can't read $1: $2" >&2; exit 2; }
}

[ -n "${SOURCE_FILES:-}" ] || { echo "$config: SOURCE_FILES is unset or empty: set it to a regex for the source files" >&2; exit 2; }
valid SOURCE_FILES "$SOURCE_FILES"
max="${MAX_FILE_LINES#"${MAX_FILE_LINES%%[!0]*}"}"
case "$MAX_FILE_LINES" in *[!0123456789]*) max="" ;; esac
[ -n "$max" ] || { echo "$config: MAX_FILE_LINES must be a whole number of 1 or more, not: '$MAX_FILE_LINES'" >&2; exit 2; }
[ ${#max} -le 9 ] || max=999999999

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git checkout: $PWD" >&2; exit 2; }
files=()
while IFS= read -r -d '' f; do files+=("$f"); done < <(git ls-files -z)
[ ${#files[@]} -gt 0 ] || exit 0

found=0
while IFS= read -r k; do
  f="${files[$((k - 1))]}"
  [ -f "$f" ] || continue
  [ -r "$f" ] || { echo "$f: can't read it" >&2; exit 2; }
  lines="$(grep -ac '' < "$f")"
  [ "$lines" -gt "$max" ] || continue
  printf '%s:%s: %s lines, more than MAX_FILE_LINES=%s: split it into files that each do one job\n' \
    "$f" "$((max + 1))" "$lines" "$max"
  found=1
done < <(for f in "${files[@]}"; do printf '%s\n' "${f//$'\n'/ }"; done | grep -anE -e "$SOURCE_FILES" | cut -d: -f1)
exit "$found"
