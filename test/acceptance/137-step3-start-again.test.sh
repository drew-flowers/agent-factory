#!/usr/bin/env bash
# #137: Given `work-issue` step 3, then it says that a refusal which says to start the branch again from the base
# is the builder's to fix. It says to start the branch again from the base and push it with `--force-with-lease`.
# The skill speaks to the builder, so "the builder's to fix" reads as "yours to fix" or "the builder's to fix".
# One sentence names a refusal that says to start the branch again, and says it's the builder's to fix. One
# sentence says to start the branch again from the base, and one says to push with --force-with-lease.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
source "$(dirname "$0")/137-lib.sh"
text="$(step3)" || exit 1
has_sentence "$text" 'refus' 'start the branch again' "(yours|the builder's) to fix" \
  || fail "step 3 doesn't say that a refusal which says to start the branch again is the builder's to fix:
$text"
has_sentence "$text" 'start the branch again from (the |its )?`?base' \
  || fail "step 3 doesn't say to start the branch again from the base:
$text"
has_sentence "$text" 'push' '--force-with-lease' \
  || fail "step 3 doesn't say to push the branch with --force-with-lease:
$text"
exit 0
