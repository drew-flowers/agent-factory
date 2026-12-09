#!/usr/bin/env bash
# #122: Given a pass verdict for the head that names the newest lock, when the gate runs with --dry-run, a
# risk:low issue and AUTO_MERGE=on, then it exits 0.
# The cases: the issue has no amendment, one amendment, and two.
source "$(dirname "$0")/../lib/factory.sh"
for locks in "0 acceptance/5" "1 acceptance/5.1" "2 acceptance/5.2"; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/122-lib.sh"
    locked_pr "${locks%% *}"
    fx_verdicts 9 "factory-verdict: pass $HEAD_SHA ${locks#* }"
    would_merge
  ) || { echo "case: ${locks%% *} amendments, and the verdict names ${locks#* }" >&2; exit 1; }
done
exit 0
