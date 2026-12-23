#!/usr/bin/env bash
# A rule: report each whole-line comment in a source file. It reads two settings in .factory/config:
#   SOURCE_FILES  a regex for the tracked files that are source files, from the checkout's root
#   COMMENT_LINE  a regex for a whole-line comment. Unset or empty: the rule is off.
# Both are grep -E regexes. A line that holds "ADR", a space and four digits isn't reported, and neither is a
# first line that starts with "#!". A newline in a file's name is a space to SOURCE_FILES.
# Prints "<file>:<line>: <what's wrong>: <what to do instead>" for each line. Exits 0 when it finds nothing, 1
# when it finds something, and 2 when a setting is wrong or it can't read a file.
# It sources source-files.sh from the folder above its own.
# Runs on macOS's bash 3.2.
#   comments.sh <checkout>
set -u
here="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 2
cd "${1:?usage: comments.sh <checkout>}" || exit 2
export LC_ALL=C
unset COMMENT_LINE
. "$here/../source-files.sh" || exit 2
[ -n "${COMMENT_LINE:-}" ] || exit 0
need_source_files
valid COMMENT_LINE "$COMMENT_LINE"

found=0
# report <file>: print a line for each whole-line comment in the file, and set found to 1 when there is one.
report() {
  local num
  while IFS= read -r num; do
    printf '%s:%s: a whole-line comment: remove it and let the code say it, or name the ADR that it follows\n' "$1" "$num"
    found=1
  done < <(grep -anE -e "$COMMENT_LINE" < "$1" | grep -avE -e 'ADR [0-9]{4}' -e '^1:#!' | cut -d: -f1)
}
each_source_file report
exit "$found"
