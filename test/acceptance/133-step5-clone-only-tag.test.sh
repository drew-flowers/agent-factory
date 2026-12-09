#!/usr/bin/env bash
# #133: Given a clone with a tag acceptance/<N>.1 that origin doesn't have, when someone runs step 5's commands,
# then they list no acceptance/<N>.1.
# The clone's tag is a plain or an annotated tag, at a commit that changes the test. Origin has acceptance/5 only.
# "List no acceptance/5.1": the output of the commands that list the amendments names acceptance/5.1 nowhere, with
# or without a prefix.
source "$(dirname "$0")/../lib/factory.sh"

for kind in plain annotated; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/133-lib.sh"
    amended_repo
    fx_write_test 5 'exit 0 # the clone-only amendment'
    fx_commit_here "Amend acceptance tests for #5"
    if [ "$kind" = plain ]; then g tag acceptance/5.1; else g tag -a acceptance/5.1 -m acceptance/5.1; fi
    fx_pr_open 5 9
    [ -z "$(fx_tag acceptance/5.1)" ] || fail "setup: origin has acceptance/5.1"
    git -C "$WORK" rev-parse -q --verify refs/tags/acceptance/5.1 >/dev/null \
      || fail "setup: the clone has no acceptance/5.1"
    run_step5
    if grep -qF 'acceptance/5.1' "$FX/list"; then fail "step 5 lists acceptance/5.1, a tag only the clone has"; fi
  ) || { echo "case: a $kind tag in the clone only" >&2; exit 1; }
done
exit 0
