#!/usr/bin/env bash
# verify-pr's step 5 (#133) follows origin from one run to the next: with no lock tags on origin its commands
# succeed and list nothing, an amendment that origin gains is listed, and one that origin deletes stops being
# listed. They leave the clone's tags as they were.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/133-lib.sh"

fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # the first lock'
fx_commit_here "Add acceptance tests for #5"
run_step5
grep -q 'acceptance' "$FX/list" && fail "step 5 lists a lock when origin has none"
grep -qiE 'fatal|error' "$OUT" && fail "step 5 fails when origin has no lock tags"

lock_on_origin acceptance/5
fx_write_test 5 'exit 0 # the amendment'
fx_commit_here "Amend acceptance tests for #5"
lock_on_origin acceptance/5.1
run_step5
grep -qxF 'acceptance/5.1' "$FX/list" || fail "step 5 doesn't list the amendment that origin gained"
grep -qF '+exit 0 # the amendment' "$OUT" || fail "step 5 doesn't show the amendment's change"

git -C "$WORK" push -q origin ":refs/tags/acceptance/5.1" 2>/dev/null || fail "setup: delete acceptance/5.1"
run_step5
grep -qF 'acceptance/5.1' "$FX/list" && fail "step 5 still lists an amendment that origin deleted"

[ -z "$(git -C "$WORK" tag -l)" ] || fail "step 5 made tags in the clone: $(git -C "$WORK" tag -l)"
exit 0
