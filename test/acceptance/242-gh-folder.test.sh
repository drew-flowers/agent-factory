#!/usr/bin/env bash
# #242: Given a scenario whose setup.sh makes a folder $EVAL_BIN/gh, when eval.sh runs it, then the agent's gh
# doesn't resolve to a gh outside EVAL_BIN.
source "$(dirname "$0")/242-lib.sh"

run_setup empty-folder 'mkdir "$EVAL_BIN/gh"'
gh_stays_in_bin "an empty folder \$EVAL_BIN/gh"

run_setup folder-with-gh 'mkdir "$EVAL_BIN/gh"
printf "#!/bin/sh\necho SCENARIO-GH\n" > "$EVAL_BIN/gh/gh"
chmod +x "$EVAL_BIN/gh/gh"'
gh_stays_in_bin "a folder \$EVAL_BIN/gh with an executable gh in it"
exit 0
