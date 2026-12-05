#!/usr/bin/env bash
# #126: Given an amendment tag acceptance/<N>.1 on origin that is an annotated tag of a commit, when the gate runs on
# the PR, then that tag isn't a reason to refuse.
# The PR is otherwise ready, with its tests at the amendment's, so the gate would merge it. The tag of a commit is
# also tried one tag deeper: an annotated tag of an annotated tag of the commit.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/126-lib.sh"

for depth in 1 2; do
  for where in base branch; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      source "$(dirname "$0")/126-lib.sh"
      pr_with_first_lock 'exit 0 # amended'
      g push -q -u origin "$BRANCH"
      target="$(git -C "$WORK" rev-parse HEAD)"
      if [ "$depth" = 2 ]; then
        git -C "$ORIGIN" tag -a inner-5.1 -m inner "$target" || fail "setup: inner tag"
        target="$(git -C "$ORIGIN" rev-parse refs/tags/inner-5.1)"
      fi
      git -C "$ORIGIN" -c advice.nestedTag=false tag -a acceptance/5.1 -m acceptance/5.1 "$target" || fail "setup: tag -a acceptance/5.1"
      [ "$(git -C "$ORIGIN" cat-file -t refs/tags/acceptance/5.1)" = tag ] || fail "setup: acceptance/5.1 isn't annotated"
      [ -n "$(fx_tag acceptance/5.1)" ] || fail "setup: acceptance/5.1 doesn't lead to a commit"
      fx_pr_open 5 9
      [ "$where" = base ] || g switch -q "$BRANCH"
      fx_gate 9 --dry-run
      grep -E "^- .*acceptance/5\.1" "$OUT" >/dev/null && fail "the gate gave acceptance/5.1 as a reason"
      expect_status 0
      expect_line "GATE: WOULD MERGE into main"
    ) || { echo "case: acceptance/5.1 an annotated tag $depth deep of a commit, clone at the $where" >&2; exit 1; }
  done
done
exit 0
