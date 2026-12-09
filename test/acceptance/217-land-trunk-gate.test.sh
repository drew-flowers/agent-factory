#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: Given land.sh, then it runs the trunk's copy of the gate, as the skills do today. The trunk's copy, not the
# one beside land.sh: land.sh may run from a PR's checkout, whose gate differs. So here the gate beside land.sh
# prints BESIDE LAND.SH, and the trunk's fake gate runs instead. The trunk is BASE_BRANCH when the default branch's
# config sets it. In a repo whose trunk has no gate, the gate beside land.sh runs. Last, the real gate: it refuses a
# copy that isn't the trunk's, and land.sh gets the PR merged all the same.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
land_repo
play gate 1 0 "TRUNK GATE"
land 9
expect_status 0
expect_line "TRUNK GATE"
grep -q BESIDE "$OUT" && fail "ran the gate beside land.sh"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  fx_branch develop main
  fx_on main
  printf 'BASE_BRANCH=develop\n' >> "$WORK/.factory/config"
  fx_commit main "The trunk is develop"
  fx_on develop
  printf '#!/usr/bin/env bash\necho "DEVELOP GATE"\n' > "$WORK/skills/work-issue/tools/merge-gate.sh"
  fx_commit develop "develop's own gate"
  land 9
  expect_status 0
  expect_line "DEVELOP GATE"
) || exit 1
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  fx_on main
  git -C "$WORK" rm -q -r skills
  fx_commit main "No gate on the trunk"
  land 9
  expect_status 0
  expect_line "BESIDE LAND.SH"
) || exit 1
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  fx_repo main on
  fx_trunk_holds_gate
  fx_pr 5 9
  LAND_DIR="$FX/real"
  mkdir -p "$LAND_DIR"
  cp "$LAND_TOOLS"/*.sh "$LAND_DIR/"
  printf '\n# a change that the trunk lacks\n' >> "$LAND_DIR/merge-gate.sh"
  STATUS=0
  (cd "$WORK" && bash "$LAND_DIR/merge-gate.sh" 9) > "$OUT" 2>&1 || STATUS=$?
  expect_status 1
  expect_output "isn't main's copy"
  STATUS=0
  (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 FACTORY_CI_START=1 bash "$LAND_DIR/land.sh" 9) > "$OUT" 2>&1 || STATUS=$?
  expect_output "GATE: MERGED into main"
  expect_result MERGED
  expect_status 0
  state_is '.pulls["9"].merged == true'
) || exit 1
exit 0
