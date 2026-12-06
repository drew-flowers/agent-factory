#!/usr/bin/env bash
# A rule: report each line of a tracked file that holds banned text, with the fix. The bans are in
# .factory/bans, as blocks with a blank line between them:
#   ban: <the banned text, as a grep -E regex>
#   in: <a regex for the tracked files that the ban covers, from the checkout's root>
#   use: <what to do instead>
# Prints "<file>:<line>: <what's wrong>: use <the fix>" for each line that holds banned text. Exits 0 when it finds
# nothing, 1 when it finds something, and 2 when it can't read .factory/bans.
# Runs on macOS's bash 3.2.
#   bans.sh <checkout>
set -u
cd "${1:?usage: bans.sh <checkout>}" || exit 2
list=.factory/bans
[ -e "$list" ] || exit 0
[ -r "$list" ] || { echo "$list: can't read it" >&2; exit 2; }

# The blocks, one entry each in these arrays.
bans=(); ins=(); uses=()
# The block being read: its first line's number, and its lines so far.
start=0; ban=""; in=""; use=""

# broken <line> <what's wrong>: say what's wrong with .factory/bans, and exit 2.
broken() { echo "$list:$1: $2" >&2; exit 2; }

# valid <regex>: whether grep -E can read the regex. grep exits 2 when it can't.
valid() { printf '' | grep -E -e "$1" >/dev/null 2>&1; [ $? -ne 2 ]; }

# end_block: check the block being read and add it to the arrays.
end_block() {
  [ "$start" = 0 ] && return
  [ -n "$ban" ] || broken "$start" "this block has no ban: line"
  [ -n "$in" ] || broken "$start" "this block has no in: line"
  [ -n "$use" ] || broken "$start" "this block has no use: line"
  valid "$ban" || broken "$start" "grep -E can't read this block's ban: regex: $ban"
  valid "$in" || broken "$start" "grep -E can't read this block's in: regex: $in"
  bans+=("$ban"); ins+=("$in"); uses+=("$use")
  start=0; ban=""; in=""; use=""
}

n=0
while IFS= read -r line || [ -n "$line" ]; do
  n=$((n + 1))
  line="${line%$'\r'}"
  # A blank line ends the block.
  case "$line" in *[![:space:]]*) ;; *) end_block; continue ;; esac
  [ "$start" = 0 ] && start=$n
  key="${line%%:*}"
  key="${key#"${key%%[![:space:]]*}"}"
  value="${line#*:}"
  # Without the spaces around the value.
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  [ "$key" != "$line" ] || broken "$n" "not a ban:, in: or use: line: $line"
  case "$key" in
    ban) [ -z "$ban" ] || broken "$n" "a second ban: line in one block"; ban="$value" ;;
    in) [ -z "$in" ] || broken "$n" "a second in: line in one block"; in="$value" ;;
    use) [ -z "$use" ] || broken "$n" "a second use: line in one block"; use="$value" ;;
    *) broken "$n" "not a ban:, in: or use: line: $line" ;;
  esac
done < "$list"
end_block
[ ${#bans[@]} -gt 0 ] || exit 0

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git checkout: $PWD" >&2; exit 2; }
# The tracked files, as git names them from the checkout's root. A read loop, as bash 3.2 has no mapfile.
files=()
while IFS= read -r -d '' f; do files+=("$f"); done < <(git ls-files -z)
[ ${#files[@]} -gt 0 ] || exit 0

found=0
i=0
while [ "$i" -lt ${#bans[@]} ]; do
  # The files that the block's in: covers, matched one name a line. A newline in a name is a space here, so each
  # name keeps its line number.
  while IFS= read -r k; do
    f="${files[$((k - 1))]}"
    # Only files on disk: a submodule, or a tracked file that was deleted, has no lines to read.
    [ -f "$f" ] || continue
    while IFS= read -r num; do
      printf '%s:%s: %s is banned: use %s\n' "$f" "$num" "${bans[$i]}" "${uses[$i]}"
      found=1
    done < <(grep -nIE -e "${bans[$i]}" -- "$f" | cut -d: -f1)
  done < <(for f in "${files[@]}"; do printf '%s\n' "${f//$'\n'/ }"; done | grep -nE -e "${ins[$i]}" | cut -d: -f1)
  i=$((i + 1))
done
exit "$found"
