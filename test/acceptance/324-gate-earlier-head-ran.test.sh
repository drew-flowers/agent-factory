#!/usr/bin/env bash
# #324: Given a ready PR whose earlier head had a CI run and whose head has none, then the gate refuses with "no CI
# ran on the head".
# The earlier head is either the commit before the head on the PR's branch, or a head that a force push replaced, as
# a rebase does. Its run ended success, or failure. Commits that aren't heads of the PR had runs too. The PR is
# otherwise ready, and AUTO_MERGE is on, so without this rule the gate would merge it. "Refuses with": the gate exits
# 1, says GATE: NOT READY, a reason line contains "no CI ran on the head", and the PR isn't merged.
source "$(dirname "$0")/../lib/factory.sh"
for earlier in parent gone; do
  for con in success failure; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      source "$(dirname "$0")/324-lib.sh"
      ci_pr
      base_and_other_branch_ran
      if [ "$earlier" = parent ]; then sha="$(git -C "$ORIGIN" rev-parse "$HEAD_SHA^")"; else sha="$(gone_head 5)"; fi
      ran "$sha" "$BRANCH" "$con"
      fx_gate 9
      expect_status 1
      expect_line "GATE: NOT READY"
      grep -E '^- ' "$OUT" | grep -qF "no CI ran on the head" || fail "no reason says: no CI ran on the head"
      state_is '.pulls["9"].merged == false'
    ) || { echo "with the earlier head: $earlier, whose run ended $con" >&2; exit 1; }
  done
done
exit 0
