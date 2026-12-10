#!/usr/bin/env bash
# #31, #50: Given a trunk that holds skills/work-issue/tools/merge-gate.sh and trunk.sh, and an otherwise ready PR
# into it, with AUTO_MERGE on, so a gate that didn't refuse would merge it:
# - when someone runs a merge-gate.sh whose content differs from the trunk's copy, then the gate exits 1. It prints
#   "GATE: NOT READY" and a line that contains the trunk's name, main, and skills/work-issue/tools/merge-gate.sh.
#   It makes no write to GitHub.
# - when a gate identical to the trunk's copy runs, from a worktree of origin/main, then it judges the PR as
#   before, so it merges.
# - when someone runs a gate whose trunk.sh differs from the trunk's copy, and whose merge-gate.sh is the trunk's,
#   then the gate exits 1. It prints "GATE: NOT READY" and a line that contains main and trunk.sh. It makes no write
#   to GitHub.
# Given a trunk that holds no skills/work-issue/tools/merge-gate.sh, when the gate runs, then it judges the PR as
# before, whatever copy of the gate runs: a copy that differs from this checkout's gate merges the ready PR.
# Given the develop setup (#50), whose default branch master sets BASE_BRANCH=develop, and only develop holds the
# gate's scripts, and a ready PR into develop:
# - when the gate runs with a merge-gate.sh that differs from develop's copy, and develop's trunk.sh, then it
#   refuses: exit 1, "GATE: NOT READY", a line that names develop and merge-gate.sh, no write to GitHub, and the PR
#   isn't merged.
# - when the gate runs with a trunk.sh that names another branch, decoy, which holds a copy of the gate whose
#   trunk.sh names decoy, and the gate that runs is that copy, then it compares itself with develop's copy and
#   refuses: exit 1, "GATE: NOT READY", a line that names develop and trunk.sh, no write to GitHub. The gate runs no
#   trunk.sh: neither the copy's nor any branch's leaves a mark.
source "$(dirname "$0")/../lib/factory.sh"
REAL_GATE="$GATE"
fx_save empty
fx_repo main on
fx_save repo
fx_trunk_holds_gate
fx_pr 5 9
fx_save holds

# expect_refusal <word> <file>: the gate refused with a line that names both, wrote nothing, and didn't merge.
expect_refusal() {
  expect_status 1
  expect_line "GATE: NOT READY"
  grep -F "$2" "$OUT" | grep -qw "$1" || fail "no line names $1 and $2"
  expect_no_writes
  state_is '.pulls["9"].merged == false'
}

GATE="$(fx_gate_copy changed)"
echo "# a change" >> "$GATE"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_refusal main "skills/work-issue/tools/merge-gate.sh"

fx_restore holds
git -C "$WORK" worktree add -q --detach "$FX/gate" origin/main >/dev/null 2>&1 || fail "worktree of origin/main"
GATE="$FX/gate/skills/work-issue/tools/merge-gate.sh"
fx_gate 9
expect_status 0
expect_line "check: pass"
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'

fx_restore holds
GATE="$(fx_gate_copy changed)"
echo "# a change" >> "$(dirname "$GATE")/trunk.sh"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_refusal main trunk.sh

fx_restore repo
fx_pr 5 9
GATE="$(fx_gate_copy changed)"
echo "# a change" >> "$GATE"
echo "# a change" >> "$(dirname "$GATE")/trunk.sh"
fx_gate 9
expect_status 0
expect_line "check: pass"
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'

GATE="$REAL_GATE"
fx_restore empty
fx_develop_repo
fx_on develop
mkdir -p "$WORK/skills/work-issue/tools"
cp "$ROOT/skills/work-issue/tools/merge-gate.sh" "$ROOT/skills/work-issue/tools/trunk.sh" "$WORK/skills/work-issue/tools/"
fx_commit develop "Add the gate's scripts"
fx_pr 5 9 develop
fx_save develop

GATE="$(fx_gate_copy changed)"
echo "# a change" >> "$GATE"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_refusal develop merge-gate.sh

fx_restore develop
git -C "$ORIGIN" cat-file -e master:skills/work-issue/tools/trunk.sh 2>/dev/null && fail "setup: master holds trunk.sh"
GATE="$(fx_gate_copy decoy)"
printf '#!/usr/bin/env bash\ntouch "%s"\necho decoy\n' "$FX/ran" > "$(dirname "$GATE")/trunk.sh"
fx_branch decoy develop
fx_on decoy
cp "$(dirname "$GATE")/merge-gate.sh" "$(dirname "$GATE")/trunk.sh" "$WORK/skills/work-issue/tools/"
fx_commit decoy "A gate that names decoy"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_refusal develop trunk.sh
[ ! -e "$FX/ran" ] || fail "the gate ran the copy's trunk.sh"
exit 0
