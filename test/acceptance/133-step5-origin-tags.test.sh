#!/usr/bin/env bash
# #133: Step 5's commands in verify-pr (see 133-lib.sh) list only the amendments on origin, and read origin's.
# - Given a clone with a branch acceptance/<N>.1, and that tag on origin, when someone runs step 5's commands, then
#   they list acceptance/<N>.1 with no tags/ prefix. Two cases: the clone has fetched origin's tag acceptance/5.1
#   too, or it hasn't. "With no prefix": every name in the listing's output that ends in acceptance/5.1 is exactly
#   acceptance/5.1, and there is at least one.
# - Given a clone with a tag acceptance/<N>.1 that origin doesn't have, then they list no acceptance/<N>.1. The
#   clone's tag is a plain or an annotated tag, at a commit that changes the test. Origin has acceptance/5 only.
#   "List no acceptance/5.1": the output of the commands that list the amendments names acceptance/5.1 nowhere,
#   with or without a prefix.
# - Given an amendment tag on origin at another commit than the clone's tag of that name, then the diff they show
#   is of origin's commit. Origin's acceptance/5.1 changes the test to one text, and the clone's acceptance/5.1, a
#   plain or an annotated tag, to another. The output of step 5's commands holds the diff of origin's text, and not
#   the clone's text.
# Each case starts from the same repo: issue 5's branch in the clone, its tests locked on origin as acceptance/5.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/133-lib.sh"
amended_repo
fx_save amended
# Step 5's commands are the same text in each case, so they are read once.
STEP5_CODE="$(step5_code)" || exit 1
step5_code() { printf '%s\n' "$STEP5_CODE"; }

for fetched in yes no; do
  fx_restore amended
  ( fx_write_test 5 'exit 0 # the amendment'
    fx_commit_here "Amend acceptance tests for #5"
    lock_on_origin acceptance/5.1
    g branch acceptance/5.1
    if [ "$fetched" = yes ]; then g fetch -q origin "refs/tags/acceptance/5.1:refs/tags/acceptance/5.1"; fi
    fx_pr_open 5 9
    run_step5
    names="$(grep -oE '[^[:space:]'\''"`]*acceptance/5\.1([^.0-9]|$)' "$FX/list" | sed -E 's/[^0-9]$//')"
    [ -n "$names" ] || fail "step 5 doesn't list acceptance/5.1"
    other="$(grep -vxF 'acceptance/5.1' <<<"$names" || true)"
    [ -z "$other" ] || fail "step 5 lists acceptance/5.1 with a prefix: $other"
  ) || { echo "case: the clone has a branch acceptance/5.1, and has fetched the tag: $fetched" >&2; exit 1; }
done

for kind in plain annotated; do
  fx_restore amended
  ( fx_write_test 5 'exit 0 # the clone-only amendment'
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

for kind in plain annotated; do
  fx_restore amended
  ( fx_write_test 5 'exit 0 # the amendment on origin'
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
