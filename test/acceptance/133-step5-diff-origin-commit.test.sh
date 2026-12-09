#!/usr/bin/env bash
# #133: Given an amendment tag on origin at another commit than the clone's tag of that name, when someone runs
# step 5's commands, then the diff they show is of origin's commit.
# Origin's acceptance/5.1 changes the test to one text, and the clone's acceptance/5.1, a plain or an annotated
# tag, to another. The output of step 5's commands holds the diff of origin's text, and not the clone's text.
source "$(dirname "$0")/../lib/factory.sh"

for kind in plain annotated; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/133-lib.sh"
    amended_repo
    fx_write_test 5 'exit 0 # the amendment on origin'
    fx_commit_here "Amend acceptance tests for #5"
    lock_on_origin acceptance/5.1
    theirs="$(git -C "$WORK" rev-parse HEAD)"
    g switch -q -c other-tests HEAD~1
    fx_write_test 5 'exit 0 # the amendment in the clone'
    fx_commit_here "Other tests"
    ours="$(git -C "$WORK" rev-parse HEAD)"
    if [ "$kind" = plain ]; then g tag acceptance/5.1; else g tag -a acceptance/5.1 -m acceptance/5.1; fi
    g switch -q "$BRANCH"
    fx_pr_open 5 9
    [ "$(fx_tag acceptance/5.1)" = "$theirs" ] || fail "setup: origin's acceptance/5.1 isn't at $theirs"
    [ "$(git -C "$WORK" rev-parse 'refs/tags/acceptance/5.1^{commit}')" = "$ours" ] \
      || fail "setup: the clone's acceptance/5.1 isn't at $ours"
    run_step5
    grep -qF '+exit 0 # the amendment on origin' "$OUT" || fail "step 5 doesn't show the diff of origin's acceptance/5.1"
    if grep -qF 'the amendment in the clone' "$OUT"; then fail "step 5 shows the clone's acceptance/5.1"; fi
  ) || { echo "case: a $kind tag in the clone at another commit" >&2; exit 1; }
done
exit 0
