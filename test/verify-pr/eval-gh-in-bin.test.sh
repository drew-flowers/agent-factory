#!/usr/bin/env bash
# eval.sh: when the agent's gh wouldn't be the one in EVAL_BIN, the scenario is an error, exit 2, and the agent
# doesn't start: a setup.sh that leaves a link to nowhere at $EVAL_BIN/gh, which the runner doesn't write through, and
# a run folder whose path has a colon, which splits EVAL_BIN on PATH.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd -P)"
FX="$(mktemp -d)"
trap 'rm -rf "$FX"' EXIT
fail() { echo "FAIL: $*" >&2; [ ! -s "$FX/out" ] || cat "$FX/out" >&2; exit 1; }

mkdir -p "$FX/bin" "$FX/tmp" "$FX/tmp:colon" "$FX/evals/evalmark/s1"
sc="$FX/evals/evalmark/s1"
echo "/evalmark go" > "$sc/prompt.md"
echo "git init -q ." > "$sc/setup.sh"
echo "- the agent lists the issues" > "$sc/rubric.md"
printf '#!/bin/sh\n: > %q\necho pass 1\n' "$FX/claude-ran" > "$FX/bin/claude"
printf '#!/bin/sh\n: > %q\n' "$FX/real-gh-ran" > "$FX/bin/gh"
chmod +x "$FX/bin/claude" "$FX/bin/gh"

# run <tmpdir>: run eval.sh once on the scenario, with TMPDIR set to <tmpdir>. Sets rc.
run() {
  rm -f "$FX/claude-ran"
  rc=0
  PATH="$FX/bin:$PATH" TMPDIR="$1" FACTORY_EVAL_SANDBOX=1 bash "$ROOT/skills/verify-pr/tools/eval.sh" --runs 1 "$sc" \
    < /dev/null > "$FX/out" 2>&1 || rc=$?
}

echo 'ln -s "$EVAL_BIN/../nowhere/gh" "$EVAL_BIN/gh"' >> "$sc/setup.sh"
run "$FX/tmp"
[ "$rc" = 2 ] || fail "a link to nowhere at \$EVAL_BIN/gh: exit $rc, not 2"
grep -q "eval: error evalmark/s1: .*gh" "$FX/out" || fail "a link to nowhere at \$EVAL_BIN/gh: no error about gh"
[ ! -e "$FX/claude-ran" ] || fail "a link to nowhere at \$EVAL_BIN/gh: the agent started"
[ -z "$(find "$FX/tmp" -path '*/nowhere*')" ] || fail "the runner wrote through the link at \$EVAL_BIN/gh"

echo "git init -q ." > "$sc/setup.sh"
run "$FX/tmp:colon"
[ "$rc" = 2 ] || fail "a run folder with a colon: exit $rc, not 2"
grep -q "eval: error evalmark/s1: .*gh" "$FX/out" || fail "a run folder with a colon: no error about gh"
[ ! -e "$FX/claude-ran" ] || fail "a run folder with a colon: the agent started"
[ ! -e "$FX/real-gh-ran" ] || fail "the gh further along PATH ran"
exit 0
