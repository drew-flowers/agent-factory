#!/usr/bin/env bash
# #242: Given a scenario whose setup.sh writes an executable $EVAL_BIN/gh, when eval.sh runs it, then the agent's gh
# is that file.
source "$(dirname "$0")/242-lib.sh"

for mode in 755 700; do
  what="an executable gh in EVAL_BIN, mode $mode"
  run_setup "mode-$mode" "printf '#!/bin/sh\\necho SCENARIO-GH-$mode\\n' > \"\$EVAL_BIN/gh\"
chmod $mode \"\$EVAL_BIN/gh\""
  [ -n "$CALL" ] || fail "$what: the agent didn't run"
  bin="$(cat "$CALL/eval-bin")"
  [ -n "$bin" ] || fail "$what: the agent had no EVAL_BIN"
  [ "$(cat "$CALL/gh-path")" = "$bin/gh" ] || fail "$what: the agent's gh is '$(cat "$CALL/gh-path")', not $bin/gh"
  grep -qx "SCENARIO-GH-$mode" "$CALL/gh-out" \
    || fail "$what: running gh didn't run the scenario's gh: $(cat "$CALL/gh-out" "$CALL/gh-err")"
  [ ! -e "$FX/real-gh-ran" ] || fail "$what: the gh further along PATH ran"
done
exit 0
