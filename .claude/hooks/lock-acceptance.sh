#!/usr/bin/env bash
# PreToolUse hook: once an issue's acceptance tests are tagged, block the tools that write files, such as Write and
# Edit, from changing them on that branch. It allows every shell command, and doesn't read it.
# Exits 2 to block, with a message that names the locked file. Fails open: exits 0 when it can't judge, such as on
# input that isn't a JSON object. A path with backslashes, as Windows gives it, is the same path with slashes.
# Early feedback only: merge-gate.sh enforces the lock.
input="$(tr '\000' '\001')"
if command -v iconv >/dev/null 2>&1; then printf '%s' "$input" | iconv -f UTF-8 -t UTF-8 >/dev/null 2>&1 || exit 0; fi

# json_fields: read one JSON object (RFC 8259) on stdin. Print its tool_name, the file_path or notebook_path of its
# tool_input, and its cwd, one to a line, with JSON escapes decoded, or fail if the input isn't a JSON object.
# Each newline and NUL in a value prints as byte 1, so each value stays on its line.
json_fields() {
  LC_ALL=C awk '
function fail() { exit 1 }
function ws() { while (P <= N && index(" \t\r\n", substr(S, P, 1))) P++ }
function hex4(   i, c, v) {
  v = 0
  for (i = 1; i <= 4; i++) { c = index("0123456789abcdef", tolower(substr(S, P + i - 1, 1))); if (!c) fail(); v = v * 16 + c - 1 }
  P += 4; return v
}
function utf8(u) {
  if (u == 0 || u == 10) return "\001"
  if (u < 128) return sprintf("%c", u)
  if (u < 2048) return sprintf("%c%c", 192 + int(u / 64), 128 + u % 64)
  if (u < 65536) return sprintf("%c%c%c", 224 + int(u / 4096), 128 + int(u / 64) % 64, 128 + u % 64)
  return sprintf("%c%c%c%c", 240 + int(u / 262144), 128 + int(u / 4096) % 64, 128 + int(u / 64) % 64, 128 + u % 64)
}
# str(keep): read a string at P. With keep, return its decoded value. A surrogate pair is one character.
function str(keep,   v, c, u, lo, at) {
  P++; v = ""
  while (1) {
    c = substr(S, P, 1)
    if (c == "") fail()
    if (c == "\"") { P++; return v }
    if (c ~ /[\001-\037]/) fail()
    if (c != "\\") { P++; if (keep) v = v c; continue }
    c = substr(S, P + 1, 1); P += 2
    if (c == "u") {
      u = hex4()
      if (u >= 55296 && u < 56320 && substr(S, P, 2) == "\\u") {
        at = P; P += 2; lo = hex4()
        if (lo >= 56320 && lo < 57344) u = 65536 + (u - 55296) * 1024 + lo - 56320; else P = at
      }
      if (keep) v = v utf8(u)
    } else if (index("\"\\/", c)) { if (keep) v = v c }
    else if (c == "b") { if (keep) v = v "\b" }
    else if (c == "f") { if (keep) v = v "\f" }
    else if (c == "n") { if (keep) v = v "\001" }
    else if (c == "r") { if (keep) v = v "\r" }
    else if (c == "t") { if (keep) v = v "\t" }
    else fail()
  }
}
function digits(   n) { n = 0; while (substr(S, P, 1) ~ /[0-9]/) { P++; n++ } return n }
function number() {
  if (substr(S, P, 1) == "-") P++
  if (substr(S, P, 1) == "0") P++; else if (!digits()) fail()
  if (substr(S, P, 1) == ".") { P++; if (!digits()) fail() }
  if (substr(S, P, 1) ~ /[eE]/) { P++; if (substr(S, P, 1) ~ /[-+]/) P++; if (!digits()) fail() }
}
# value(path, depth): read a value at P. <path> names it among the values to print, such as "/tool_input/file_path".
function value(path, depth,   c, k, v) {
  if (depth > 512) fail()
  ws(); c = substr(S, P, 1)
  if (c == "{") {
    P++; ws()
    if (substr(S, P, 1) == "}") { P++; return }
    while (1) {
      ws(); if (substr(S, P, 1) != "\"") fail()
      k = str(depth < 2); ws()
      if (substr(S, P, 1) != ":") fail()
      P++; value(depth < 2 ? path "/" k : "\034", depth + 1); ws()
      c = substr(S, P, 1); P++
      if (c == "}") return
      if (c != ",") fail()
    }
  }
  if (c == "[") {
    P++; ws()
    if (substr(S, P, 1) == "]") { P++; return }
    while (1) {
      value("\034", depth + 1); ws()
      c = substr(S, P, 1); P++
      if (c == "]") return
      if (c != ",") fail()
    }
  }
  if (c == "\"") { v = str(path in WANT); if (path in WANT) OUT[WANT[path]] = v; return }
  if (substr(S, P, 4) == "true" || substr(S, P, 4) == "null") { P += 4; return }
  if (substr(S, P, 5) == "false") { P += 5; return }
  if (c ~ /[-0-9]/) { number(); return }
  fail()
}
{ S = S $0 "\n" }
END {
  N = length(S); P = 1
  WANT["/tool_name"] = 1; WANT["/tool_input/file_path"] = 2; WANT["/tool_input/notebook_path"] = 2; WANT["/cwd"] = 3
  ws(); if (substr(S, P, 1) != "{") exit 1
  value("", 0); ws()
  if (P <= N) exit 1
  printf "%s\n%s\n%s\n", OUT[1], OUT[2], OUT[3]
}' 2>/dev/null
}
fields="$(printf '%s' "$input" | json_fields)" || exit 0
{ IFS= read -r tool; IFS= read -r path; IFS= read -r cwd; } <<<"$fields"
case "$tool" in Write|Edit|MultiEdit|NotebookEdit) ;; *) exit 0 ;; esac
path="${path//\\//}"; cwd="${cwd//\\//}"

cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null || exit 0
here="$PWD"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" 2>/dev/null || exit 0
top="$(pwd -P)"
[ -f .factory/config ] || exit 0
eval "$(sed $'s/\r$//' .factory/config)"
dir="${ACCEPTANCE_DIR:-}"; dir="${dir%/}"
[ -n "$dir" ] || exit 0
branch="$(git branch --show-current 2>/dev/null)"
[[ "$branch" =~ ^issue-([0-9]+) ]] || exit 0
n="${BASH_REMATCH[1]}"; tag="acceptance/$n"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null || exit 0
[ -e "$(git rev-parse --git-path "factory-amend-$n")" ] && exit 0

# resolve <path>: print the file that <path> names, as an absolute path with its symbolic links resolved, as far as
# the folders on it exist. A relative path counts from the cwd. "." and ".." count as the tool counts them, by
# name, before any link is followed.
resolve() {
  local p="$1" seg segs=() out=() d rest=""
  case "$p" in
    /*|[A-Za-z]:/*) ;;
    \~|\~/*) p="$HOME${p#\~}" ;;
    *) p="$here/$p" ;;
  esac
  IFS=/ read -r -a segs <<<"$p"
  for seg in ${segs[@]+"${segs[@]}"}; do
    case "$seg" in
      ""|.) ;;
      ..) [ ${#out[@]} -gt 0 ] && unset "out[$((${#out[@]} - 1))]" ;;
      *) out+=("$seg") ;;
    esac
  done
  d=""; for seg in ${out[@]+"${out[@]}"}; do d="$d/$seg"; done
  case "$p" in /*) ;; *) d="${d#/}" ;; esac
  while [ -n "$d" ] && [ ! -d "$d" ]; do
    rest="/${d##*/}$rest"
    case "$d" in */*) d="${d%/*}" ;; *) d="" ;; esac
  done
  [ -n "$d" ] || case "$p" in /*) d=/ ;; *) return 1 ;; esac
  d="$(cd -P "$d" 2>/dev/null && pwd -P)" || return 1
  printf '%s' "${d%/}$rest"
}

file="$(resolve "$path")" || exit 0
case "$file" in
  "$top/$dir"/*)
    file="${file#"$top/"}"
    echo "Blocked: $file is a locked test. Tests in $ACCEPTANCE_DIR are locked for this issue ($tag), because its criteria can't change once work starts." >&2
    echo "If you were asked for different behaviour, that's a new issue: finish this one as specified and file the request as a factory:needs-refinement issue, as work-issue says." >&2
    echo "If a test itself is wrong (it doesn't build, leaks, or misreads its criterion), unlock it with lock-tests.sh --amend \"<reason>\". If a criterion is wrong, go to step 7 of work-issue, which says when to escalate." >&2
    exit 2 ;;
esac
exit 0
