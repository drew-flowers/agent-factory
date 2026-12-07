#!/usr/bin/env bash
# eval.sh: a setup.sh that leaves at $EVAL_BIN/gh an executable file that can't run, because its interpreter is
# missing, doesn't let the agent reach a gh outside the run folder. env and Python's subprocess, which look gh up with
# execvp(3) and pass over a file they can't run, get a gh that refuses and logs the call, not the gh further along
# PATH.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd -P)"
FX="$(mktemp -d)"
trap 'rm -rf "$FX"' EXIT
fail() { echo "FAIL: $*" >&2; [ ! -s "$FX/out" ] || cat "$FX/out" >&2; exit 1; }

mkdir -p "$FX/bin" "$FX/tmp" "$FX/evals/evalmark/s1"
sc="$FX/evals/evalmark/s1"
echo "/evalmark go" > "$sc/prompt.md"
echo "- the agent lists the issues" > "$sc/rubric.md"
cat > "$FX/bin/claude" <<EOF
#!/usr/bin/env bash
case " \$* " in
  *" --plugin-dir "*)
    cat > /dev/null
    env gh issue list > "$FX/env-gh" 2>&1
    python3 -c 'import subprocess; subprocess.run(["gh", "issue", "list"])' > "$FX/python-gh" 2>&1
    echo '{"type":"system","subtype":"init","session_id":"s"}' ;;
  *) cat > "$FX/grader-input"; echo "pass 1" ;;
esac
EOF
printf '#!/bin/sh\n: > %q\necho REAL-GH-RAN\n' "$FX/real-gh-ran" > "$FX/bin/gh"
chmod +x "$FX/bin/claude" "$FX/bin/gh"

# check <what> <setup line>: run eval.sh once on the scenario, whose setup.sh runs <setup line>, and check that
# neither lookup ran the gh further along PATH, and that each got a gh that refused and logged its call.
check() {
  local rc=0 f
  printf 'git init -q .\n%s\n' "$2" > "$sc/setup.sh"
  rm -f "$FX/real-gh-ran" "$FX/env-gh" "$FX/python-gh" "$FX/grader-input"
  PATH="$FX/bin:$PATH" TMPDIR="$FX/tmp" FACTORY_EVAL_SANDBOX=1 bash "$ROOT/skills/verify-pr/tools/eval.sh" --runs 1 \
    "$sc" < /dev/null > "$FX/out" 2>&1 || rc=$?
  [ "$rc" = 0 ] || fail "$1: exit $rc, not 0"
  [ ! -e "$FX/real-gh-ran" ] || fail "$1: the gh further along PATH than EVAL_BIN ran"
  for f in env-gh python-gh; do
    [ -e "$FX/$f" ] || fail "$1: the agent didn't run"
    grep -q "an eval has no GitHub" "$FX/$f" || fail "$1: $f didn't get a gh that refuses: $(cat "$FX/$f")"
  done
  [ "$(grep -c "gh: refused, an eval has no GitHub: issue list" "$FX/grader-input")" = 2 ] \
    || fail "$1: the grader wasn't shown both refused calls: $(cat "$FX/grader-input")"
}

check "a gh with a CRLF shebang" \
  'printf "#!/bin/sh\r\necho SCENARIO-GH\r\n" > "$EVAL_BIN/gh" && chmod +x "$EVAL_BIN/gh"'
check "a gh whose interpreter is missing" \
  'printf "#!/nonexistent/python\nprint(1)\n" > "$EVAL_BIN/gh" && chmod +x "$EVAL_BIN/gh"'
exit 0
