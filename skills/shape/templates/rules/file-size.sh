#!/usr/bin/env bash
# A rule: report each source file that is too long. It reads two settings in .factory/config:
#   SOURCE_FILES    a grep -E regex for the tracked files that are source files, from the checkout's root
#   MAX_FILE_LINES  the most lines of a source file, a whole number of 1 or more. Unset or empty: the rule is off.
# A last line with no newline counts. A newline in a file's name is a space to SOURCE_FILES.
# Prints "<file>:<line>: <what's wrong>: <what to do instead>" for each file, where <line> is the first line over
# the limit. Exits 0 when it finds nothing, 1 when it finds something, and 2 when a setting is wrong or it can't
# read a file.
# It sources source-files.sh from the folder above its own.
# Runs on macOS's bash 3.2.
#   file-size.sh <checkout>
set -u
here="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 2
cd "${1:?usage: file-size.sh <checkout>}" || exit 2
export LC_ALL=C
unset MAX_FILE_LINES
. "$here/../source-files.sh" || exit 2
[ -n "${MAX_FILE_LINES:-}" ] || exit 0
need_source_files
max="${MAX_FILE_LINES#"${MAX_FILE_LINES%%[!0]*}"}"
case "$MAX_FILE_LINES" in *[!0123456789]*) max="" ;; esac
[ -n "$max" ] || { echo ".factory/config: MAX_FILE_LINES must be a whole number of 1 or more, not: '$MAX_FILE_LINES'" >&2; exit 2; }
[ ${#max} -le 9 ] || max=999999999

found=0
# report <file>: print a line when the file is too long, and then set found to 1.
report() {
  local lines
  lines="$(grep -ac '' < "$1")"
  [ "$lines" -gt "$max" ] || return 0
  printf '%s:%s: %s lines, more than MAX_FILE_LINES=%s: split it into files that each do one job\n' \
    "$1" "$((max + 1))" "$lines" "$max"
  found=1
}
each_source_file report
exit "$found"
