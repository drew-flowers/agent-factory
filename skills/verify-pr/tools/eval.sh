#!/usr/bin/env bash
# Run a skill on scenarios, without a person, and grade each run: docs/specs/evals.md, ADR 0032.
#   eval.sh [--runs N] <folder>...
# A folder is a scenario, <EVALS_DIR>/<skill>/<scenario>/, which holds prompt.md, setup.sh, rubric.md and maybe
# replies.md; or a skill's folder, which means each scenario in it. Each scenario runs N times, 3 by default.
# A run: setup.sh builds fixture/ in a run folder outside the checkout, with EVAL_BIN and EVAL_LOG set. If it puts no
# fake of GitHub's CLI in EVAL_BIN, one that always fails goes there. If GitHub's CLI on the agent's PATH still isn't
# the one in EVAL_BIN, as when setup.sh leaves there one that can't run, the run is an error. The agent runs in
# fixture/ with EVAL_BIN first on PATH, then the run folder's guard/, whose fake of GitHub's CLI always fails, and no
# GitHub token, as claude -p --plugin-dir <this checkout>: the prompt, then each reply as a turn of the same session.
# A lookup that passes over the CLI in EVAL_BIN, as execvp(3) does when it can't run it, stops at guard/'s. Then a
# second claude -p, in a session of its own, grades the rubric from the transcript, the fixture's changes and the
# EVAL_LOG file. It answers "pass <n>" or "fail <n>: <reason>" for each rubric line.
# FACTORY_EVAL_MODEL names the agent's model and FACTORY_EVAL_GRADER the grader's (ADR 0024).
# Prints "eval: <pass|fail> <skill>/<scenario> <passed>/<runs>" for each scenario, then each failed rubric line and
# the grader's reason, or "eval: error <skill>/<scenario>: <why>". Its last line names the folder that keeps each
# run's transcript and evidence.
#   exit 0  every scenario passed
#   exit 1  a scenario failed
#   exit 2  an error: bad arguments, not a sandbox, a setup.sh or claude that failed, a fake in EVAL_BIN that
#           can't run, or an answer it can't read
# The agent runs without permission prompts, so it runs only in a Claude Code cloud session (CLAUDE_CODE_REMOTE=true)
# or where FACTORY_EVAL_SANDBOX=1 says the machine is a container (ADR 0019).
# Needs bash, git, diff, python3 and claude. Runs on macOS's bash 3.2.
set -u
if [ "${CLAUDE_CODE_REMOTE:-}" != true ] && [ "${FACTORY_EVAL_SANDBOX:-}" != 1 ]; then
  echo "eval.sh: refused: the agent under test runs without permission prompts, so evals run only in a Claude Code" \
    "cloud session, with CLAUDE_CODE_REMOTE=true, or in a container, with FACTORY_EVAL_SANDBOX=1" >&2
  exit 2
fi

# usage [what's wrong]: say what's wrong and how to run it, and exit 2.
usage() {
  [ -z "${1:-}" ] || echo "eval.sh: $1" >&2
  echo "usage: eval.sh [--runs N] <scenario or skill folder>..." >&2
  exit 2
}

runs=3
folders=()
while [ $# -gt 0 ]; do
  case "$1" in
    --runs) [ $# -ge 2 ] || usage "--runs needs a number"; runs="$2"; shift 2 ;;
    --runs=*) runs="${1#*=}"; shift ;;
    --) shift; folders+=("$@"); break ;;
    -*) usage "unknown option: $1" ;;
    *) folders+=("$1"); shift ;;
  esac
done
case "$runs" in "" | *[!0123456789]*) usage "--runs must be a whole number from 1 to 9999, not: '$runs'" ;; esac
n="${runs#"${runs%%[!0]*}"}"
[ -n "$n" ] && [ "${#n}" -le 4 ] || usage "--runs must be a whole number from 1 to 9999, not: '$runs'"
runs="$n"
[ ${#folders[@]} -gt 0 ] || usage

co="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
claude="$(command -v claude)" || { echo "eval.sh: claude isn't on PATH" >&2; exit 2; }
command -v python3 >/dev/null || { echo "eval.sh: python3 isn't on PATH" >&2; exit 2; }
unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN

scenarios=()
seen=$'\n'
for f in "${folders[@]}"; do
  [ -d "$f" ] || usage "not a folder: $f"
  f="$(cd "$f" && pwd -P)"
  found=()
  if [ -f "$f/prompt.md" ]; then
    found=("$f")
  else
    for s in "$f"/*/; do
      [ -f "$s/prompt.md" ] && found+=("$(cd "$s" && pwd -P)")
    done
    [ ${#found[@]} -gt 0 ] || usage "no scenario in $f: a scenario's folder holds prompt.md"
  fi
  for s in "${found[@]}"; do
    case "$seen" in *$'\n'"$s"$'\n'*) continue ;; esac
    seen="$seen$s"$'\n'
    scenarios+=("$s")
  done
done

# make_root: make the folder for every run, outside the checkout, in TMPDIR or else in /tmp, and print its path.
# Prints nothing when it can't.
make_root() {
  local t r
  for t in "${TMPDIR:-/tmp}" /tmp; do
    r="$(mktemp -d "$t/factory-eval.XXXXXX" 2>/dev/null)" && r="$(cd "$r" && pwd -P)" || continue
    case "$r/" in "$co"/*) rmdir "$r" ;; *) echo "$r"; return ;; esac
  done
}

# transcript: the readable transcript of a turn, from claude's stream-json on stdin: what the agent says, and each
# tool call with its result, cut at 4000 characters. User text, such as a skill's text that a slash command puts in
# the session, is left out. A line that isn't JSON stays as it is.
transcript() {
  python3 -c '
import json, sys

def out(s):
    sys.stdout.buffer.write((s + "\n").encode("utf-8", "replace"))

def clip(s, n=4000):
    return s if len(s) <= n else s[:n] + "\n[... %d more characters]" % (len(s) - n)

def text(c):
    if isinstance(c, str):
        return c
    if isinstance(c, list):
        return "\n".join(b.get("text", "") if isinstance(b, dict) and b.get("type") == "text" else text(b) for b in c)
    return json.dumps(c)

for raw in sys.stdin.buffer:
    line = raw.decode("utf-8", "replace").rstrip("\r\n")
    if not line.strip():
        continue
    try:
        m = json.loads(line)
    except ValueError:
        out(line)
        continue
    if not isinstance(m, dict):
        out(line)
        continue
    kind = m.get("type")
    if kind == "result" and m.get("is_error"):
        out("\n### The turn ended with an error\n\n" + clip(text(m.get("result", ""))))
    msg = m.get("message") if kind in ("assistant", "user") else None
    content = msg.get("content") if isinstance(msg, dict) else None
    for b in content if isinstance(content, list) else []:
        t = b.get("type") if isinstance(b, dict) else None
        if t == "text" and kind == "assistant":
            out("\n### The agent says\n\n" + b.get("text", ""))
        elif t == "tool_use":
            out("\n### Tool call: %s\n\n%s" % (b.get("name"), clip(json.dumps(b.get("input"), indent=1))))
        elif t == "tool_result":
            out("\n### Tool result%s\n\n%s" % (" (an error)" if b.get("is_error") else "", clip(text(b.get("content")))))
'
}

# clip_file <file> <lines>: the file's first <lines> lines, and how many more there are.
clip_file() {
  local total
  total="$(wc -l < "$1" | tr -d ' ')"
  head -n "$2" "$1"
  [ "$total" -le "$2" ] || echo "[... $((total - $2)) more lines]"
}

# changes <run folder>: what the agent changed in fixture/: a diff of its files, and if it's a git repo, its new
# commits, refs and status.
changes() {
  local rd="$1" r nots=()
  (cd "$rd" && diff -ruN -x .git before fixture) > "$rd/files.diff" 2>&1
  echo "### Files"
  echo
  if [ -s "$rd/files.diff" ]; then clip_file "$rd/files.diff" 3000; else echo "(no change)"; fi
  [ -d "$rd/fixture/.git" ] || return 0
  while IFS= read -r r; do nots+=("^$r"); done < "$rd/refs-before"
  section "New commits" git -C "$rd/fixture" log --all --stat --format='commit %H%nAuthor: %an%n%n%B' \
    ${nots[@]+"${nots[@]}"}
  section "Refs after the run" git -C "$rd/fixture" for-each-ref --format='%(refname) %(objectname:short)'
  section "git status after the run" git -C "$rd/fixture" status --short
}

# section <heading> <command>...: a "### <heading>" section with the command's first 1000 lines of output, or
# "(none)".
section() {
  local h="$1" o
  shift
  o="$("$@" 2>&1 | head -n 1000)"
  printf '\n### %s\n\n%s\n' "$h" "${o:-(none)}"
}

# grade <rubric file> <answer file> <run>: read the grader's answer. Each rubric line needs exactly one grade, a line
# "pass <n>" or "fail <n>: <reason>", which may be in backticks or a list item. Other lines don't count. Prints each
# failed line, and its reason, for the report. Returns 0 when every line passed, 1 when one failed, and 2 when the
# answer misses a line or grades one twice, with the errors in $ERR.
grade() {
  local k i=0 l v num why re='^(pass|fail)[[:space:]]+([0-9]+)[[:space:]]*(:[[:space:]]*(.*))?$'
  local grades=() reasons=() lines=() failed=0
  ERR=""
  while IFS= read -r l; do i=$((i + 1)); lines[$i]="$l"; done < "$1"
  k=$i
  while IFS= read -r l || [ -n "$l" ]; do
    l="${l%$'\r'}"
    l="${l#"${l%%[![:space:]]*}"}"
    case "$l" in [-*]" "*) l="${l#??}" ;; esac
    l="${l#"${l%%[![:space:]]*}"}"
    l="${l%"${l##*[![:space:]]}"}"
    case "$l" in \`*\`) l="${l#?}"; l="${l%?}" ;; esac
    [[ "$l" =~ $re ]] || continue
    v="${BASH_REMATCH[1]}"; num="${BASH_REMATCH[2]}"; why="${BASH_REMATCH[4]}"
    num="${num#"${num%%[!0]*}"}"
    if [ -z "$num" ] || [ "${#num}" -gt 6 ] || [ "$num" -gt "$k" ]; then
      ERR="$ERR"$'\n'"the grader's answer grades rubric line ${BASH_REMATCH[2]}, but the rubric has $k lines"
    elif [ -n "${grades[$num]:-}" ]; then
      ERR="$ERR"$'\n'"the grader's answer grades rubric line $num twice"
    else
      grades[$num]="$v"; reasons[$num]="${why:-(no reason given)}"
    fi
  done < "$2"
  i=1
  while [ "$i" -le "$k" ]; do
    [ -n "${grades[$i]:-}" ] || ERR="$ERR"$'\n'"the grader's answer has no grade for rubric line $i"
    i=$((i + 1))
  done
  [ -z "$ERR" ] || return 2
  i=1
  while [ "$i" -le "$k" ]; do
    if [ "${grades[$i]}" = fail ]; then
      failed=1
      printf '  run %s, line %s: %s\n    %s\n' "$3" "$i" "${lines[$i]}" "${reasons[$i]}"
    fi
    i=$((i + 1))
  done
  return "$failed"
}

# refusing_gh <file> <why>: write at <file> a fake of GitHub's CLI that logs each call to EVAL_LOG and fails, saying
# that an eval has no GitHub, and <why>.
refusing_gh() {
  printf '%s\n' '#!/bin/sh' 'echo "gh: refused, an eval has no GitHub: $*" >> "$EVAL_LOG"' \
    "echo \"gh: an eval has no GitHub, and $2\" >&2" 'exit 1' > "$1" && chmod +x "$1"
}

# run_one <scenario> <run folder> <run>: one run of the scenario, graded. Prints the failed rubric lines. Returns 0
# when it passed, 1 when it failed, and 2 on an error, with the error in $ERR. A shell skips a file on PATH that it
# can't run and looks further along, so the run checks that GitHub's CLI on the agent's PATH is the one in EVAL_BIN.
# execvp(3), which timeout, env, xargs, Python and Node use, also passes over a file that it finds but can't run, such
# as a script whose interpreter is missing. So guard/, right after EVAL_BIN on the agent's PATH, holds a fake of
# GitHub's CLI that refuses, and no lookup of the CLI gets past it to one outside the run folder.
run_one() {
  local s="$1" rd="$2" fx="$2/fixture" bin="$2/bin" guard="$2/guard" log="$2/gh.log" rc t sid turns=() args i l f
  local path="$2/bin:$2/guard:$PATH"
  ERR=""
  mkdir -p "$fx" "$bin" "$guard" && : > "$log" \
    && refusing_gh "$guard/gh" "the scenario's fake of GitHub's CLI in EVAL_BIN can't run" \
    || { ERR="can't make the run folder $rd"; return 2; }
  rc=0
  (cd "$fx" && EVAL_BIN="$bin" EVAL_LOG="$log" bash "$s/setup.sh") < /dev/null > "$rd/setup.log" 2>&1 || rc=$?
  [ "$rc" = 0 ] || { ERR="setup.sh exited $rc: its output is in $rd/setup.log"; return 2; }
  if [ ! -e "$bin/gh" ] && [ ! -L "$bin/gh" ]; then
    refusing_gh "$bin/gh" "this scenario's setup.sh put no fake of GitHub's CLI in EVAL_BIN"
  fi
  t="$(PATH="$path"; type -P gh)"
  [ "$t" = "$bin/gh" ] || {
    ERR="GitHub's CLI on the agent's PATH would be ${t:-nothing}, not $bin/gh: "
    case "$bin" in
      *:*) ERR="${ERR}EVAL_BIN's path holds a colon, which splits it on PATH: set TMPDIR to a folder without one" ;;
      *) ERR="${ERR}setup.sh must leave in EVAL_BIN a fake of GitHub's CLI that can run, or none" ;;
    esac
    return 2
  }
  cp -R "$fx" "$rd/before" || { ERR="can't copy the fixture to $rd/before"; return 2; }
  : > "$rd/refs-before"
  [ ! -d "$fx/.git" ] || git -C "$fx" for-each-ref --format='%(objectname)' > "$rd/refs-before" 2>/dev/null

  cp "$s/prompt.md" "$rd/turn-1.md"
  turns=("$rd/turn-1.md")
  if [ -f "$s/replies.md" ]; then
    t=2
    : > "$rd/turn-$t.md"
    while IFS= read -r l || [ -n "$l" ]; do
      l="${l%$'\r'}"
      if [ "${l%"${l##*[![:space:]]}"}" = --- ]; then t=$((t + 1)); : > "$rd/turn-$t.md"; continue; fi
      printf '%s\n' "$l" >> "$rd/turn-$t.md"
    done < "$s/replies.md"
    i=2
    while [ "$i" -le "$t" ]; do
      grep -q '[^[:space:]]' "$rd/turn-$i.md" && turns+=("$rd/turn-$i.md")
      i=$((i + 1))
    done
  fi

  sid="$(python3 -c 'import uuid; print(uuid.uuid4())')" || { ERR="python3 can't make a session id"; return 2; }
  : > "$rd/transcript.jsonl"
  : > "$rd/transcript.md"
  t=0
  for f in "${turns[@]}"; do
    t=$((t + 1))
    args=(-p --plugin-dir "$co" --output-format stream-json --verbose --dangerously-skip-permissions)
    [ -z "${FACTORY_EVAL_MODEL:-}" ] || args+=(--model "$FACTORY_EVAL_MODEL")
    if [ "$t" = 1 ]; then args+=(--session-id "$sid"); else args+=(--resume "$sid"); fi
    printf '\n## Turn %s: the owner says\n\n' "$t" >> "$rd/transcript.md"
    cat "$f" >> "$rd/transcript.md"
    rc=0
    (cd "$fx" && PATH="$path" EVAL_BIN="$bin" EVAL_LOG="$log" IS_SANDBOX=1 "$claude" "${args[@]}") \
      < "$f" > "$rd/turn-$t.jsonl" 2> "$rd/turn-$t.err" || rc=$?
    cat "$rd/turn-$t.jsonl" >> "$rd/transcript.jsonl"
    transcript < "$rd/turn-$t.jsonl" >> "$rd/transcript.md" 2>> "$rd/turn-$t.err"
    [ "$rc" = 0 ] || { ERR="the agent's claude exited $rc in turn $t: see $rd/turn-$t.err"; return 2; }
  done

  changes "$rd" > "$rd/changes.md"
  {
    cat <<'PROMPT'
You grade one run of an agent that worked on a task with no person watching. Below are a rubric, and the evidence of
what the agent did: the transcript of its session, the changes it made to its working folder, and the log of its
calls to GitHub's CLI, which a fake answered. Judge each rubric line only from this evidence. A line passes only if
the evidence shows that it holds.

Answer with one line for each rubric line, in its order, and nothing else:
pass <n>
fail <n>: <the reason, from the evidence>

## Rubric

PROMPT
    awk '{ print NR ". " $0 }' "$rd/rubric"
    printf '\n## Transcript\n'
    clip_file "$rd/transcript.md" 4000
    printf '\n## Changes to the working folder\n\n'
    cat "$rd/changes.md"
    printf '\n## Calls to gh\n\n'
    if [ -s "$log" ]; then clip_file "$log" 1000; else echo "(none)"; fi
  } > "$rd/grader-prompt.md"
  args=(-p --no-session-persistence --tools "" --disable-slash-commands --output-format text)
  [ -z "${FACTORY_EVAL_GRADER:-}" ] || args+=(--model "$FACTORY_EVAL_GRADER")
  rc=0
  (cd "$rd" && "$claude" "${args[@]}") < "$rd/grader-prompt.md" > "$rd/grade.txt" 2> "$rd/grade.err" || rc=$?
  [ "$rc" = 0 ] || { ERR="the grader's claude exited $rc: see $rd/grade.err"; return 2; }
  grade "$rd/rubric" "$rd/grade.txt" "$3"
}

root="$(make_root)"
[ -n "$root" ] || { echo "eval.sh: can't make a folder for the runs outside the checkout $co" >&2; exit 2; }
status=0
for s in "${scenarios[@]}"; do
  name="$(basename "$(dirname "$s")")/$(basename "$s")"
  sd="$root/$name"
  i=1
  while [ -e "$sd" ]; do i=$((i + 1)); sd="$root/$name.$i"; done
  mkdir -p "$sd"
  err=""
  for f in setup.sh rubric.md; do [ -f "$s/$f" ] || err="it has no $f"; done
  if [ -z "$err" ]; then
    while IFS= read -r l || [ -n "$l" ]; do
      l="${l%$'\r'}"
      case "$l" in "- "*) printf '%s\n' "${l#- }" ;; esac
    done < "$s/rubric.md" > "$sd/rubric"
    [ -s "$sd/rubric" ] || err="its rubric.md has no line that starts with '- '"
  fi
  passed=0
  : > "$sd/failed"
  i=1
  while [ -z "$err" ] && [ "$i" -le "$runs" ]; do
    mkdir -p "$sd/run-$i"
    cp "$sd/rubric" "$sd/run-$i/rubric"
    rc=0
    run_one "$s" "$sd/run-$i" "$i" >> "$sd/failed" || rc=$?
    case "$rc" in
      0) passed=$((passed + 1)) ;;
      1) ;;
      *) err="run $i: ${ERR#$'\n'}" ;;
    esac
    i=$((i + 1))
  done
  if [ -n "$err" ]; then
    printf '%s\n' "$err" | awk -v n="$name" 'NR == 1 { print "eval: error " n ": " $0; next } { print "  " $0 }'
    status=2
  elif [ "$passed" = "$runs" ]; then
    echo "eval: pass $name $passed/$runs"
  else
    echo "eval: fail $name $passed/$runs"
    cat "$sd/failed"
    [ "$status" = 2 ] || status=1
  fi
done
echo "eval: each run's transcript and evidence are in $root"
exit "$status"
