#!/usr/bin/env bash
# PreToolUse hook: once an issue's acceptance tests are tagged, block the tools that write files, such as Write and
# Edit, from changing them on that branch. It allows every shell command, and doesn't read it.
# Exits 2 to block, with a message that names the locked file. Fails open: exits 0 when it can't judge, such as on
# input that isn't a JSON object.
# Early feedback only: merge-gate.sh enforces the lock.
input="$(tr '\000' '\001')"
# is_object: the input is a JSON object, as far as this hook needs: UTF-8 text with no raw control characters other
# than white space, that starts with { and has its brackets balanced outside its strings.
is_object() {
  printf '%s' "$input" | tr -d '\t\r\n' | LC_ALL=C grep -q "$(printf '[\001-\037]')" && return 1
  if command -v iconv >/dev/null 2>&1; then printf '%s' "$input" | iconv -f UTF-8 -t UTF-8 >/dev/null 2>&1 || return 1; fi
  printf '%s' "$input" | LC_ALL=C awk '
{ s = s $0 "\n" }
END {
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (str) { if (c == "\\") i++; else if (c == "\"") str = 0; continue }
    if (c ~ /[ \t\r\n]/) continue
    if (open && !d) exit 1
    if (!open && c != "{") exit 1
    if (c == "\"") str = 1
    else if (c == "{" || c == "[") { open = 1; d++ }
    else if (c == "}" || c == "]") d--
  }
  exit !(open && !d && !str)
}'
}
is_object || exit 0
flat="$(printf '%s' "$input" | sed -E 's#[\\/]+#/#g')"

# field <key regex>: the string value of the last key on a line that matches, with each run of slashes and
# backslashes as one slash.
field() { printf '%s' "$flat" | sed -nE "s/.*\"($1)\"[[:space:]]*:[[:space:]]*\"([^\"]*)\".*/\\2/p" | head -1; }
case "$(field tool_name)" in Write|Edit|MultiEdit|NotebookEdit) ;; *) exit 0 ;; esac
path="$(field 'file_path|notebook_path')"
cwd="$(field cwd)"

cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null || exit 0
prefix="$(git rev-parse --show-prefix 2>/dev/null)"
here="${PWD%/}"; ltop="${here%"/${prefix%/}"}"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" 2>/dev/null || exit 0
top="$PWD"
[ -f .factory/config ] || exit 0
eval "$(sed $'s/\r$//' .factory/config)"
dir="${ACCEPTANCE_DIR:-}"; dir="${dir%/}"
[ -n "$dir" ] || exit 0
branch="$(git branch --show-current 2>/dev/null)"
[[ "$branch" =~ ^issue-([0-9]+) ]] || exit 0
n="${BASH_REMATCH[1]}"; tag="acceptance/$n"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null || exit 0
[ -e "$(git rev-parse --git-path "factory-amend-$n")" ] && exit 0

# rel <path>: print <path> relative to the top of the checkout, or fail if it's outside it. The top may be named
# with or without its symbolic links resolved. A path in another checkout counts from its ACCEPTANCE_DIR.
rel() {
  local p="$1" seg out=() segs=() i abs=""
  case "$p" in /*|~*|[A-Za-z]:/*) abs=1 ;; *) p="$prefix$p" ;; esac
  IFS=/ read -r -a segs <<<"$p"
  for seg in ${segs[@]+"${segs[@]}"}; do
    case "$seg" in
      ""|.) ;;
      ..) if [ ${#out[@]} -gt 0 ]; then unset "out[$((${#out[@]} - 1))]"; elif [ -z "$abs" ]; then return 1; fi ;;
      *) out+=("$seg") ;;
    esac
  done
  p=""; for i in ${out[@]+"${out[@]}"}; do p="$p/$i"; done
  if [ -z "$abs" ]; then printf '%s' "${p#/}"; return 0; fi
  case "$1" in /*) ;; *) p="${p#/}" ;; esac
  case "$p" in
    "$top"|"$ltop") p="" ;;
    "$top"/*) p="${p#"$top"/}" ;;
    "$ltop"/*) p="${p#"$ltop"/}" ;;
    */"$dir"|*/"$dir"/*) p="$dir${p##*/"$dir"}" ;;
    *) return 1 ;;
  esac
  printf '%s' "$p"
}

file="$(rel "$path")" || exit 0
case "$file" in
  "$dir"/*)
    echo "Blocked: $file is a locked test. Tests in $ACCEPTANCE_DIR are locked for this issue ($tag), because its criteria can't change once work starts." >&2
    echo "If you were asked for different behaviour, that's a new issue: finish this one as specified and file the request as a factory:needs-refinement issue, as work-issue says." >&2
    echo "If a test itself is wrong (it doesn't build, leaks, or misreads its criterion), unlock it with lock-tests.sh --amend \"<reason>\". If the criteria are wrong, escalate as work-issue step 7 says." >&2
    exit 2 ;;
esac
exit 0
