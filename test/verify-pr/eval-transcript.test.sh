#!/usr/bin/env bash
# eval.sh: the grader gets the agent's text, its tool calls and their results from claude's stream-json, but no user
# text, such as a skill's body that a slash command puts in the session. A grade in backticks or a list item counts.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd -P)"
FX="$(mktemp -d)"
trap 'rm -rf "$FX"' EXIT
fail() { echo "FAIL: $*" >&2; [ ! -s "$FX/out" ] || cat "$FX/out" >&2; exit 1; }

mkdir -p "$FX/bin" "$FX/tmp" "$FX/evals/evalmark/s1"
sc="$FX/evals/evalmark/s1"
echo "/evalmark go" > "$sc/prompt.md"
echo "git init -q ." > "$sc/setup.sh"
printf -- '- the agent lists the files\n- the agent asks why\n' > "$sc/rubric.md"
cat > "$FX/bin/claude" <<EOF
#!/usr/bin/env bash
case " \$* " in
  *" --plugin-dir "*) cat > /dev/null; cat "$FX/stream.jsonl" ;;
  *) cat > "$FX/grader-input"; printf -- '- \`pass 1\`\n* fail 2: it never asked \`why\`\n' ;;
esac
EOF
chmod +x "$FX/bin/claude"
cat > "$FX/stream.jsonl" <<'JSON'
{"type":"system","subtype":"init","session_id":"s"}
{"type":"user","message":{"role":"user","content":[{"type":"text","text":"USER-TEXT-SKILL-BODY"}]}}
{"type":"assistant","message":{"content":[{"type":"text","text":"AGENT-TEXT"},{"type":"tool_use","id":"t1","name":"Bash","input":{"command":"ls TOOL-INPUT"}}]}}
{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"t1","content":[{"type":"text","text":"TOOL-RESULT"}]}]}}
{"type":"assistant","message":"not an object"}
not json at all: RAW-LINE
JSON

status=0
(cd "$ROOT" && PATH="$FX/bin:$PATH" TMPDIR="$FX/tmp" FACTORY_EVAL_SANDBOX=1 \
  bash skills/verify-pr/tools/eval.sh --runs 1 "$sc") < /dev/null > "$FX/out" 2>&1 || status=$?
[ "$status" = 1 ] || fail "expected exit 1, got $status"
for want in AGENT-TEXT TOOL-INPUT TOOL-RESULT RAW-LINE; do
  grep -qF "$want" "$FX/grader-input" || fail "the grader didn't get $want"
done
! grep -qF USER-TEXT-SKILL-BODY "$FX/grader-input" || fail "the grader got user text from the stream"
grep -qx 'eval: fail evalmark/s1 0/1' "$FX/out" || fail "no line 'eval: fail evalmark/s1 0/1'"
grep -qF 'it never asked `why`' "$FX/out" || fail "the reason lost its backticks"
exit 0
