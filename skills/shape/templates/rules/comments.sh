#!/usr/bin/env bash
# A rule: report each whole-line comment in a source file. It reads two settings in .factory/config:
#   SOURCE_FILES  a regex for the tracked files that are source files, from the checkout's root
#   COMMENT_LINE  a regex for a whole-line comment. Unset or empty: the rule is off.
# Both are grep -E regexes. A line that holds "ADR", a space and four digits isn't reported, and neither is a
# first line that starts with "#!". A newline in a file's name is a space to SOURCE_FILES.
# Prints "<file>:<line>: <what's wrong>: <what to do instead>" for each line. Exits 0 when it finds nothing, 1
# when it finds something, and 2 when a setting is wrong or it can't read a file.
# Runs on macOS's bash 3.2.
#   comments.sh <checkout>
set -u
cd "${1:?usage: comments.sh <checkout>}" || exit 2
export LC_ALL=C
config=.factory/config
[ -e "$config" ] || exit 0
[ -f "$config" ] && [ -r "$config" ] || { echo "$config: can't read it" >&2; exit 2; }
unset SOURCE_FILES COMMENT_LINE
set +u
eval "$(sed $'s/\r$//' "$config")" || { echo "$config: the shell can't read it" >&2; exit 2; }
set -u
[ -n "${COMMENT_LINE:-}" ] || exit 0

# valid <setting> <regex>: exit 2, naming the setting, unless grep -E can read the regex. grep exits 2 when it
# can't.
valid() {
  printf '' | grep -E -e "$2" >/dev/null 2>&1
  [ $? -ne 2 ] || { echo "$config: grep -E can't read $1: $2" >&2; exit 2; }
}

[ -n "${SOURCE_FILES:-}" ] || { echo "$config: SOURCE_FILES is unset or empty: set it to a regex for the source files" >&2; exit 2; }
valid SOURCE_FILES "$SOURCE_FILES"
valid COMMENT_LINE "$COMMENT_LINE"

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git checkout: $PWD" >&2; exit 2; }
files=()
while IFS= read -r -d '' f; do files+=("$f"); done < <(git ls-files -z)
[ ${#files[@]} -gt 0 ] || exit 0

found=0
while IFS= read -r k; do
  f="${files[$((k - 1))]}"
  [ -f "$f" ] || continue
  [ -r "$f" ] || { echo "$f: can't read it" >&2; exit 2; }
  while IFS= read -r num; do
    printf '%s:%s: a whole-line comment: remove it and let the code say it, or name the ADR that it follows\n' "$f" "$num"
    found=1
  done < <(grep -anE -e "$COMMENT_LINE" < "$f" | grep -avE -e 'ADR [0-9]{4}' -e '^1:#!' | cut -d: -f1)
done < <(for f in "${files[@]}"; do printf '%s\n' "${f//$'\n'/ }"; done | grep -anE -e "$SOURCE_FILES" | cut -d: -f1)
exit "$found"
