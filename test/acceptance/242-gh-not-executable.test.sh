#!/usr/bin/env bash
# #242: Given a scenario whose setup.sh writes $EVAL_BIN/gh and doesn't make it executable, when eval.sh runs it,
# then the agent's gh doesn't resolve to a gh outside EVAL_BIN.
source "$(dirname "$0")/242-lib.sh"

for mode in 644 600 444 000; do
  run_setup "mode-$mode" "printf '#!/bin/sh\\necho SCENARIO-GH\\n' > \"\$EVAL_BIN/gh\"
chmod $mode \"\$EVAL_BIN/gh\""
  gh_stays_in_bin "a gh in EVAL_BIN with mode $mode"
done
exit 0
