#!/usr/bin/env bash
# #137: Given `work-issue` step 3, then it says that a first lock is one commit on top of the base and changes only
# files in `ACCEPTANCE_DIR`.
# One sentence names a first lock and "one commit on top of" the base. One sentence, the same or another, says it
# changes only files in ACCEPTANCE_DIR. The step names ACCEPTANCE_DIR, not a path.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
source "$(dirname "$0")/137-lib.sh"
text="$(step3)" || exit 1
has_sentence "$text" 'first lock' 'one commit on top of (the |its )?base' \
  || fail "step 3 doesn't say that a first lock is one commit on top of the base:
$text"
has_sentence "$text" 'chang' 'only (the )?files in `?acceptance_dir' \
  || fail "step 3 doesn't say that a first lock changes only files in ACCEPTANCE_DIR:
$text"
exit 0
