#!/usr/bin/env bash
# #662: For every lock tag or branch of issue 5 that only the clone has, or has at another commit than origin,
# base-check.sh main 5 runs the tests of origin's newest lock. Edges: a plain tag, an annotated tag, a branch named
# acceptance/5. States: origin has acceptance/5 alone, and also acceptance/5.1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
source "$(dirname "$0")/662-lib.sh"

base_repo
fx_issue_branch 5 main
issue_test 5 first-lock
fx_commit_here "Add acceptance tests for #5"
g push -q origin "HEAD:refs/tags/acceptance/5"
g switch -q -c amended
issue_test 5 amendment
fx_commit_here "Amend acceptance tests for #5"
amendment="$(git -C "$WORK" rev-parse HEAD)"
g switch -q -c decoy "$BRANCH"
issue_test 5 decoy
fx_commit_here "A lock that origin doesn't have"
decoy="$(git -C "$WORK" rev-parse HEAD)"
g switch -q "$BRANCH"
finish_pr
fx_save repo

for amended in 0 1; do
  for edge in plain annotated branch; do
    ( fx_restore repo
      want=first-lock
      [ "$amended" = 0 ] || { g push -q origin "$amendment:refs/tags/acceptance/5.1"; want=amendment; }
      # acceptance/5 is at another commit than on origin, and acceptance/5.2 is only in the clone.
      for name in acceptance/5 acceptance/5.1 acceptance/5.2; do
        case "$edge" in
          plain) g tag -f "$name" "$decoy" ;;
          annotated) g tag -f -a "$name" -m "$name" "$decoy" ;;
          branch) g branch -f "$name" "$decoy" ;;
        esac
      done
      base_check main 5
      expect_status 1
      expect_ran "$want"
    ) || { echo "with a $edge in the clone, amendment on origin: $amended" >&2; exit 1; }
  done
done
exit 0
