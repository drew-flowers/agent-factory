#!/usr/bin/env bash
# #229: Given a scenario folder with prompt.md, setup.sh and rubric.md, when eval.sh <folder> runs, then setup.sh
# runs in an empty fixture/ with EVAL_BIN and EVAL_LOG set, and the agent starts in that fixture/ with EVAL_BIN
# first on PATH.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent says hello"
cat > "$SC/setup.sh" <<SETUP
ls -A > "$FX/setup-ls"
pwd -P > "$FX/setup-pwd"
printf '%s' "\${EVAL_BIN-unset}" > "$FX/setup-bin"
printf '%s' "\${EVAL_LOG-unset}" > "$FX/setup-log"
printf '#!/bin/sh\necho tool-from-bin\n' > "\$EVAL_BIN/evaltool"
chmod +x "\$EVAL_BIN/evaltool"
SETUP
agent 'evaltool > "$FAKE_CALL/tool-out" 2>&1'

run_eval --runs 1 "$SC"
expect_status 0
[ -f "$FX/setup-pwd" ] || fail "setup.sh didn't run"
fixture="$(cat "$FX/setup-pwd")"
[ "${fixture##*/}" = fixture ] || fail "setup.sh ran in $fixture, not in a folder named fixture"
[ ! -s "$FX/setup-ls" ] || fail "fixture/ wasn't empty when setup.sh started: $(cat "$FX/setup-ls")"
bin="$(cat "$FX/setup-bin")"
[ "$bin" != unset ] && [ -n "$bin" ] || fail "setup.sh ran without EVAL_BIN"
[ -n "$(real "$bin")" ] || fail "EVAL_BIN isn't a folder: $bin"
log="$(cat "$FX/setup-log")"
[ "$log" != unset ] && [ -n "$log" ] || fail "setup.sh ran without EVAL_LOG"

[ "$(ncalls agent)" = 1 ] || fail "expected one agent call, got $(ncalls agent)"
call="$(calls agent)"
[ "$(cat "$call/cwd")" = "$fixture" ] || fail "the agent started in $(cat "$call/cwd"), not in $fixture"
path="$(grep '^PATH=' "$call/env" | head -n 1)"
path="${path#PATH=}"
[ "$(real "${path%%:*}")" = "$(real "$bin")" ] || fail "the agent's PATH doesn't start with EVAL_BIN ($bin): $path"
[ "$(cat "$call/tool-out")" = tool-from-bin ] || fail "the agent couldn't run a tool from EVAL_BIN"
exit 0
