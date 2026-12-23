# shellcheck shell=bash
# What the rules comments.sh and file-size.sh share: the config and the list of source files. A rule changes to the
# checkout's root, unsets the settings of its own, then sources this file. setup.sh installs it as
# .factory/source-files.sh. It reads .factory/config, and ends the rule with exit 0 when there is no config, and with
# exit 2 when it can't read it. SOURCE_FILES is a grep -E regex for the tracked files that are source files, from the
# checkout's root. A newline in a file's name is a space to it. Runs on macOS's bash 3.2.
config=.factory/config
[ -e "$config" ] || exit 0
[ -f "$config" ] && [ -r "$config" ] || { echo "$config: can't read it" >&2; exit 2; }
unset SOURCE_FILES
set +u
eval "$(sed $'s/\r$//' "$config")" || { echo "$config: the shell can't read it" >&2; exit 2; }
set -u

# valid <setting> <regex>: exit 2, naming the setting, unless grep -E can read the regex. grep exits 2 when it
# can't.
valid() {
  printf '' | grep -E -e "$2" >/dev/null 2>&1
  [ $? -ne 2 ] || { echo "$config: grep -E can't read $1: $2" >&2; exit 2; }
}

# need_source_files: exit 2 unless SOURCE_FILES holds a regex that grep -E can read.
need_source_files() {
  [ -n "${SOURCE_FILES:-}" ] || { echo "$config: SOURCE_FILES is unset or empty: set it to a regex for the source files" >&2; exit 2; }
  valid SOURCE_FILES "$SOURCE_FILES"
}

# each_source_file <command>: run <command> <file> for each tracked file on disk that SOURCE_FILES matches. It exits
# 2 when the folder isn't a git checkout or it can't read such a file.
each_source_file() {
  local files f k
  git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git checkout: $PWD" >&2; exit 2; }
  files=()
  while IFS= read -r -d '' f; do files+=("$f"); done < <(git ls-files -z)
  [ ${#files[@]} -gt 0 ] || return 0
  while IFS= read -r k; do
    f="${files[$((k - 1))]}"
    [ -f "$f" ] || continue
    [ -r "$f" ] || { echo "$f: can't read it" >&2; exit 2; }
    "$1" "$f"
  done < <(for f in "${files[@]}"; do printf '%s\n' "${f//$'\n'/ }"; done | grep -anE -e "$SOURCE_FILES" | cut -d: -f1)
}
