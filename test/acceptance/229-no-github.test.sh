#!/usr/bin/env bash
# #229: Given a setup.sh that puts no gh in EVAL_BIN, when the agent runs gh, then the command fails and says that an
# eval has no GitHub. A real gh further along PATH doesn't run. A setup.sh that does put a gh there keeps it.
source "$(dirname "$0")/229-lib.sh"

# A gh further along PATH than EVAL_BIN, as on a machine with GitHub's CLI installed.
printf '#!/bin/sh\necho REAL-GH-RAN\n' > "$FX/bin/gh"
chmod +x "$FX/bin/gh"
scenario evalmark s1 "the agent lists the issues"
agent 'gh issue list > "$FAKE_CALL/gh-out" 2> "$FAKE_CALL/gh-err"; echo $? > "$FAKE_CALL/gh-status"'

run_eval --runs 1 "$SC"
expect_status 0
call="$(calls agent)"
[ -f "$call/gh-status" ] || fail "the agent didn't run"
[ "$(cat "$call/gh-status")" != 0 ] || fail "gh succeeded in an eval"
! grep -q REAL-GH-RAN "$call/gh-out" || fail "the gh further along PATH ran"
cat "$call/gh-out" "$call/gh-err" | grep -qi 'no GitHub' \
  || fail "gh's failure doesn't say that an eval has no GitHub: $(cat "$call/gh-out" "$call/gh-err")"

reset_calls
cat >> "$SC/setup.sh" <<'SETUP'
printf '#!/bin/sh\necho SCENARIO-GH\n' > "$EVAL_BIN/gh"
chmod +x "$EVAL_BIN/gh"
SETUP
run_eval --runs 1 "$SC"
expect_status 0
call="$(calls agent)"
[ "$(cat "$call/gh-status")" = 0 ] && grep -q SCENARIO-GH "$call/gh-out" \
  || fail "the scenario's own gh in EVAL_BIN didn't run: $(cat "$call/gh-out" "$call/gh-err")"
exit 0
