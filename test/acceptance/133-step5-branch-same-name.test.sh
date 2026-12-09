#!/usr/bin/env bash
# #133: Given a clone with a branch acceptance/<N>.1, and that tag on origin, when someone runs step 5's commands,
# then they list acceptance/<N>.1 with no tags/ prefix.
# Two cases: the clone has fetched origin's tag acceptance/5.1 too, or it hasn't. "With no prefix": every name in
# the listing's output that ends in acceptance/5.1 is exactly acceptance/5.1, and there is at least one.
source "$(dirname "$0")/../lib/factory.sh"

for fetched in yes no; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/133-lib.sh"
    amended_repo
    fx_write_test 5 'exit 0 # the amendment'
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
exit 0
