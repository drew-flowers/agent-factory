#!/usr/bin/env bash
# PreToolUse hook: once an issue's acceptance tests are tagged, block writes to them on that branch.
# Reading and running them stays allowed. This gives instant feedback. merge-gate.sh is the real
# enforcement, because no hook can read every shell command. Fails open, so a broken hook can't stop all work.
input="$(cat)"
# Windows paths arrive with escaped backslashes.
flat="$(printf '%s' "$input" | sed -E 's#\\+#/#g')"
# Judge the checkout the agent is working in, which may be a worktree.
cwd="$(printf '%s' "$flat" | sed -nE 's/.*"cwd"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)"
cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null || exit 0
# Where the command starts, relative to the top of the checkout.
prefix="$(git rev-parse --show-prefix 2>/dev/null)"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" 2>/dev/null || exit 0
top="$PWD"
[ -f .factory/config ] || exit 0
# eval, as macOS's bash 3.2 sources a process substitution as nothing. $'...' puts a real CR in the pattern,
# because BSD sed reads \r as r.
eval "$(sed $'s/\r$//' .factory/config)"
branch="$(git branch --show-current 2>/dev/null)"
[[ "$branch" =~ ^issue-([0-9]+) ]] || exit 0
n="${BASH_REMATCH[1]}"; tag="acceptance/$n"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null || exit 0
# lock-tests.sh --amend opens the tests for fixing; the tags stay guarded.
amending=""; [ -e "$(git rev-parse --git-path "factory-amend-$n")" ] && amending=1

block() {
  echo "Blocked: $1. Tests in $ACCEPTANCE_DIR are locked for this issue ($tag), because its criteria can't change once work starts." >&2
  echo "If you were asked for different behaviour, that's a new issue: finish this one as specified and file the request as a factory:needs-refinement issue, as work-issue says." >&2
  echo "If a test itself is wrong (it doesn't build, leaks, or misreads its criterion), unlock it with lock-tests.sh --amend \"<reason>\". If the criteria are wrong, escalate as work-issue step 7 says." >&2
  exit 2
}

case "$flat" in
  *'"tool_name":"Bash"'*|*'"tool_name": "Bash"'*|*'"tool_name":"PowerShell"'*|*'"tool_name": "PowerShell"'*) ;;
  *)
    path="$(printf '%s' "$flat" | sed -nE 's/.*"(file_path|notebook_path)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -1)"
    [ -n "$amending" ] && exit 0
    case "$path" in */"$ACCEPTANCE_DIR"/*|"$ACCEPTANCE_DIR"/*) block "this edit targets a locked test" ;; esac
    exit 0
    ;;
esac

# A shell command is judged by what it writes, not by the text it holds. The awk below reads the command out of
# the JSON and splits it the way the shell does: one line per simple command, its words joined by \037, with
# quotes removed. Heredoc bodies and comments are dropped. A word that a redirection writes to starts with \036,
# and one that a redirection or here-string reads starts with \035.
ps=0; case "$flat" in *'"PowerShell"'*) ps=1 ;; esac
lexed="$(printf '%s' "$input" | LC_ALL=C awk -v ps="$ps" -v SQ="'" '
function hexval(h,   i, c, v) {
  v = 0; h = tolower(h)
  for (i = 1; i <= 4; i++) { c = index("0123456789abcdef", substr(h, i, 1)); if (!c) return -1; v = v * 16 + c - 1 }
  return v
}
function word_end(d,   w) {
  if (!INW[d]) return
  w = CUR[d]; CUR[d] = ""; INW[d] = 0
  if (HD[d]) { ND++; DL[ND] = w; DS[ND] = (HD[d] == 2); HD[d] = 0; return }
  if (RD[d]) { w = (RD[d] == 1 ? "\036" : "\035") w; RD[d] = 0 }
  WC[d]++; W[d, WC[d]] = w
}
function cmd_end(d,   i, line) {
  word_end(d)
  if (WC[d] > 0) {
    line = W[d, 1]; for (i = 2; i <= WC[d]; i++) line = line "\037" W[d, i]
    gsub(/\n/, " ", line); print line
  }
  WC[d] = 0; RD[d] = 0; HD[d] = 0
}
# After a newline: skip the bodies of the heredocs that the line opened.
function bodies(   k, e, line) {
  for (k = 1; k <= ND; k++) {
    while (P <= N) {
      e = index(substr(S, P), "\n")
      if (e) { line = substr(S, P, e - 1); P += e } else { line = substr(S, P); P = N + 1 }
      if (DS[k]) sub(/^\t+/, "", line)
      if (line == DL[k]) break
    }
  }
  ND = 0
}
# Inside double quotes. $( ... ) in them is a command of its own.
function dq(d,   c, nx, rest) {
  while (P <= N) {
    # The plain text up to the next quote, escape or $, in one piece.
    if (!match(rest = substr(S, P), DQ)) { CUR[d] = CUR[d] rest; P = N + 1; return }
    CUR[d] = CUR[d] substr(rest, 1, RSTART - 1); P += RSTART - 1
    c = substr(S, P, 1); P++
    if (c == "\"") return
    if (c == ESC && P <= N) {
      nx = substr(S, P, 1)
      if (ps || index("\"\\$`\n", nx)) { P++; if (nx != "\n") CUR[d] = CUR[d] nx; continue }
    }
    if (c == "$" && substr(S, P, 1) == "(") { P++; lex(d + 1); continue }
    CUR[d] = CUR[d] c
  }
}
# Commands at depth d, until the end or, inside $( ... ), the closing parenthesis.
function lex(d,   c, q, nx) {
  WC[d] = 0; CUR[d] = ""; INW[d] = 0; RD[d] = 0; HD[d] = 0; PD[d] = 0
  while (P <= N) {
    c = substr(S, P, 1); P++
    if (c == ESC) {
      if (P <= N) { nx = substr(S, P, 1); P++; if (nx != "\n") { CUR[d] = CUR[d] nx; INW[d] = 1 } }
      continue
    }
    if (c == SQ) {
      q = index(substr(S, P), SQ); if (!q) q = N - P + 2
      CUR[d] = CUR[d] substr(S, P, q - 1); P += q; INW[d] = 1; continue
    }
    if (c == "\"") { INW[d] = 1; dq(d); continue }
    if (c == "$" && substr(S, P, 1) == "(") { P++; INW[d] = 1; lex(d + 1); continue }
    if (c == " " || c == "\t" || c == "\r") { word_end(d); continue }
    if (c == "#" && !INW[d]) { while (P <= N && substr(S, P, 1) != "\n") P++; continue }
    if (c == "\n") { cmd_end(d); if (ND) bodies(); continue }
    if (c == ">" || (c == "&" && substr(S, P, 1) == ">")) {
      if (c == "&") P++
      else if (INW[d] && CUR[d] ~ /^[0-9]+$/) { CUR[d] = ""; INW[d] = 0 }
      word_end(d)
      while (substr(S, P, 1) == ">" || substr(S, P, 1) == "|") P++
      if (substr(S, P, 1) == "&") {
        P++
        if (substr(S, P, 1) ~ /[0-9-]/) { while (substr(S, P, 1) ~ /[0-9-]/) P++; continue }
      }
      RD[d] = 1; continue
    }
    if (c == "<") {
      if (INW[d] && CUR[d] ~ /^[0-9]+$/) { CUR[d] = ""; INW[d] = 0 }
      word_end(d)
      if (substr(S, P, 2) == "<<") { P += 2; RD[d] = 2; continue }
      if (substr(S, P, 1) == "<") { P++; HD[d] = 1; if (substr(S, P, 1) == "-") { P++; HD[d] = 2 }; continue }
      if (substr(S, P, 1) == "(") continue
      if (substr(S, P, 1) == "&") { P++; while (substr(S, P, 1) ~ /[0-9-]/) P++; continue }
      RD[d] = 2; continue
    }
    if (c == "(") { cmd_end(d); PD[d]++; continue }
    if (c == ")") { cmd_end(d); if (PD[d] > 0) PD[d]--; else if (d > 0) return; continue }
    if (c == ";" || c == "&" || c == "|") { cmd_end(d); continue }
    CUR[d] = CUR[d] c; INW[d] = 1
  }
  cmd_end(d)
}
{ s = s $0 "\n" }
END {
  # The command: the JSON string after the first "command" key.
  i = 0
  while (!found && (j = index(substr(s, i + 1), "\"command\"")) > 0) {
    i += j
    if (i > 1 && substr(s, i - 1, 1) == "\\") continue
    k = i + 9; while (substr(s, k, 1) ~ /[ \t\r\n]/) k++
    if (substr(s, k, 1) != ":") continue
    k++; while (substr(s, k, 1) ~ /[ \t\r\n]/) k++
    if (substr(s, k, 1) == "\"") found = k + 1
  }
  if (!found) exit
  # Copy the text between escapes in one piece, so the time a long command takes grows with its length, not its square.
  S = ""; i = found
  while (match(rest = substr(s, i), /["\\]/)) {
    S = S substr(rest, 1, RSTART - 1); i += RSTART
    if (substr(rest, RSTART, 1) == "\"") break
    e = substr(s, i, 1); i++
    if (e == "n") c = "\n"; else if (e == "t") c = "\t"; else if (e == "r") c = "\r"
    else if (e == "b" || e == "f") c = " "
    else if (e == "u") { v = hexval(substr(s, i, 4)); i += 4; c = (v >= 32 && v < 127) ? sprintf("%c", v) : (v == 10 ? "\n" : "?") }
    else c = e
    S = S c
  }
  N = length(S); P = 1; ND = 0
  # PowerShell escapes with a backtick, and reads a backslash as part of a path.
  ESC = ps ? "`" : "\\"
  DQ = ps ? "[\"`$]" : "[\"\\\\$]"
  lex(0)
}')" || exit 0

# The locked tests: the files in ACCEPTANCE_DIR at the lock tag and its amendments.
locked=()
while IFS= read -r -d '' f; do locked+=("$f"); done < <(
  for t in $(git tag -l "$tag" "$tag.*"); do git ls-tree -r -z --name-only "$t" -- "${ACCEPTANCE_DIR%/}"; done)

# rel <path>: print <path> relative to the top of the checkout, or fail if it's outside it. A path in another
# checkout counts from its ACCEPTANCE_DIR.
rel() {
  local p="${1//\\//}" seg out=() segs=() i
  case "$p" in
    "$top") p="" ;;
    "$top"/*) p="${p#"$top"/}" ;;
    /*|~*|[A-Za-z]:/*)
      case "$p" in
        */"${ACCEPTANCE_DIR%/}"|*/"${ACCEPTANCE_DIR%/}"/*) p="${ACCEPTANCE_DIR%/}${p##*/"${ACCEPTANCE_DIR%/}"}" ;;
        *) return 1 ;;
      esac ;;
    *) p="$prefix$p" ;;
  esac
  IFS=/ read -r -a segs <<<"$p"
  for seg in ${segs[@]+"${segs[@]}"}; do
    case "$seg" in
      ""|.) ;;
      ..) [ ${#out[@]} -gt 0 ] || return 1; unset "out[$((${#out[@]} - 1))]" ;;
      *) out+=("$seg") ;;
    esac
  done
  p=""; for i in ${out[@]+"${out[@]}"}; do p="$p/$i"; done
  printf '%s' "${p#/}"
}
# is_test <path>: <path>, which may be a glob, names a locked test.
is_test() {
  local p f; p="$(rel "$1")" || return 1
  # shellcheck disable=SC2053 # the path may be a glob, as the shell would expand it.
  for f in ${locked[@]+"${locked[@]}"}; do [[ "$f" == $p ]] && return 0; done
  return 1
}
# holds_test <path>: <path> is a locked test, or a directory that holds one.
holds_test() {
  local p f; p="$(rel "$1")" || return 1
  [ -n "$p" ] || return 0
  # shellcheck disable=SC2053
  for f in ${locked[@]+"${locked[@]}"}; do [[ "$f" == $p || "$f" == $p/* ]] && return 0; done
  return 1
}
# into_test <target> <source>...: copying or moving the sources to <target> writes a locked test.
into_test() {
  local to="$1" s; shift
  is_test "$to" && return 0
  case "$to" in */) ;; *) [ -d "$to" ] || holds_test "$to" || return 1 ;; esac
  for s in "$@"; do is_test "${to%/}/${s##*/}" && return 0; done
  return 1
}
# is_lock <word>: <word> names a lock tag, alone or as the destination of a refspec.
is_lock() {
  local w="${1#+}"; w="${w##*:}"
  [[ "$w" =~ ^(refs/tags/)?acceptance/[0-9]+(\.[0-9]+)?$ ]]
}

# judge <word>...: block one simple command if it writes to the locked tests or a lock tag.
judge() {
  local w p name args=() pos=() opts=() seen="" to="" i last
  # Redirections write wherever they are in the command.
  for w in "$@"; do
    case "$w" in
      $'\036'*) [ -z "$amending" ] && is_test "${w#?}" && block "this command writes to the locked tests" ;;
      $'\035'*) ;;
      *) args+=("$w") ;;
    esac
  done
  set -- ${args[@]+"${args[@]}"}
  # Skip variable assignments, keywords and commands that run the next one.
  while [ $# -gt 0 ]; do
    case "$1" in
      sudo|env|command|builtin|exec|nohup|time|nice|then|do|else|elif|if|while|until|'!'|'{') shift ;;
      *=*) [[ "$1" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]] && shift || break ;;
      *) break ;;
    esac
  done
  [ $# -gt 0 ] || return 0
  name="$(printf '%s' "${1##*/}" | tr '[:upper:]' '[:lower:]')"; shift
  if [ "$name" = cd ]; then
    if p="$(rel "${1:-$top}")"; then prefix="${p:+$p/}"; else prefix="/outside/"; fi
    return 0
  fi
  if [ "$name" = git ]; then
    # git's own options come before the subcommand.
    while [ $# -gt 0 ]; do
      case "$1" in -C|-c|--git-dir|--work-tree|--namespace) shift 2 ;; -*) shift ;; *) break ;; esac
    done
    [ $# -gt 0 ] || return 0
    name="git-$1"; shift
  fi
  for w in "$@"; do
    if [ -n "$seen" ]; then pos+=("$w")
    elif [ "$w" = -- ]; then seen=1
    elif [ "${#w}" -gt 1 ] && [ "${w#-}" != "$w" ]; then opts+=("$w")
    else pos+=("$w"); fi
  done
  # The lock tags.
  case "$name" in
    git-tag)
      local write=""
      for w in ${opts[@]+"${opts[@]}"}; do
        case "$w" in -d|--delete|-f|--force|-[a-zA-Z]*[df]*) write=1 ;; esac
      done
      if [ -z "$write" ]; then
        write=1
        for w in ${opts[@]+"${opts[@]}"}; do
          case "$w" in -l|--list|-v|--verify|-n*|--contains*|--no-contains*|--merged*|--no-merged*|--points-at*) write="" ;; esac
        done
      fi
      if [ -n "$write" ]; then
        for w in ${pos[@]+"${pos[@]}"}; do is_lock "$w" && block "this command changes the lock tag"; done
      fi
      return 0 ;;
    git-push)
      local force=""
      for w in ${opts[@]+"${opts[@]}"}; do
        case "$w" in --force*|--delete|--mirror|--prune|-[fd]*|-[a-zA-Z]*[fd]*) force=1 ;; esac
      done
      for w in ${pos[@]+"${pos[@]}"}; do
        is_lock "$w" || continue
        case "$w" in +*|:*) block "this command changes the lock tag" ;; esac
        [ -z "$force" ] || block "this command changes the lock tag"
      done
      return 0 ;;
    git-update-ref)
      for w in ${pos[@]+"${pos[@]}"}; do is_lock "$w" && block "this command changes the lock tag"; done
      return 0 ;;
  esac
  [ -z "$amending" ] || return 0
  # The locked tests.
  case "$name" in
    rm|unlink|shred|rmdir|remove-item|ri|del|erase|git-rm|git-clean)
      for w in ${pos[@]+"${pos[@]}"}; do holds_test "$w" && block "this command changes the locked tests"; done ;;
    mv|move-item|mi|move|git-mv|cp|copy-item|cpi|copy|ln|install)
      [ ${#pos[@]} -gt 0 ] || return 0
      for w in ${opts[@]+"${opts[@]}"}; do case "$w" in --target-directory=*) to="${w#*=}" ;; -t?*) to="${w#-t}" ;; esac; done
      for ((i = 0; i < ${#opts[@]}; i++)); do [ "${opts[i]}" = -t ] && to="${pos[0]}"; done
      for ((i = 0; i < ${#opts[@]}; i++)); do [ "$(printf '%s' "${opts[i]}" | tr '[:upper:]' '[:lower:]')" = -destination ] && to="${pos[${#pos[@]} - 1]}"; done
      last=$((${#pos[@]} - 1))
      [ -n "$to" ] || to="${pos[last]}"
      if [ "${name#*mv}" != "$name" ] || [ "$name" = move-item ] || [ "$name" = mi ] || [ "$name" = move ]; then
        for ((i = 0; i < last; i++)); do holds_test "${pos[i]}" && block "this command changes the locked tests"; done
      fi
      into_test "$to" ${pos[@]+"${pos[@]}"} && block "this command changes the locked tests" ;;
    tee|touch|truncate|set-content|sc|add-content|ac|out-file|new-item|ni)
      for w in ${pos[@]+"${pos[@]}"}; do is_test "$w" && block "this command changes the locked tests"; done ;;
    dd)
      for w in ${pos[@]+"${pos[@]}"}; do case "$w" in of=*) is_test "${w#of=}" && block "this command changes the locked tests" ;; esac; done ;;
    sed|perl|ruby)
      for w in ${opts[@]+"${opts[@]}"}; do
        case "$w" in --in-place*|-i*|-[a-zA-Z]*i*)
          for p in ${pos[@]+"${pos[@]}"}; do is_test "$p" && block "this command edits the locked tests in place"; done
          return 0 ;;
        esac
      done ;;
    git-checkout|git-restore|git-reset|git-stash|git-apply|git-am|git-cherry-pick|git-revert)
      for w in ${pos[@]+"${pos[@]}"}; do is_test "$w" && block "this git command changes the locked tests"; done ;;
  esac
  return 0
}

while IFS= read -r line; do
  [ -n "$line" ] || continue
  words=()
  IFS=$'\037' read -r -a words <<<"$line"
  judge ${words[@]+"${words[@]}"}
done <<<"$lexed"
exit 0
