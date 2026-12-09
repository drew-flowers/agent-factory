#!/usr/bin/env bash
# #50: Given the develop setup: the default branch's .factory/config sets BASE_BRANCH=develop, and only develop
# holds the gate's scripts. When the gate runs with a trunk.sh that names another branch, then it compares
# itself with develop's copy and refuses.
# The other branch, decoy, holds a copy of the gate whose trunk.sh names decoy, and the gate that runs is that
# copy, so comparing with decoy would find no difference. The PR is otherwise ready, into develop, with
# AUTO_MERGE on there. "Refuses": exit 1, "GATE: NOT READY", a line that names develop and trunk.sh, no write to
# GitHub. The gate runs no trunk.sh: neither the copy's nor any branch's leaves a mark.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_on develop
mkdir -p "$WORK/skills/work-issue/tools"
cp "$ROOT/skills/work-issue/tools/merge-gate.sh" "$ROOT/skills/work-issue/tools/trunk.sh" "$WORK/skills/work-issue/tools/"
fx_commit develop "Add the gate's scripts"
git -C "$ORIGIN" cat-file -e master:skills/work-issue/tools/trunk.sh 2>/dev/null && fail "setup: master holds trunk.sh"
GATE="$(fx_gate_copy decoy)"
printf '#!/usr/bin/env bash\ntouch "%s"\necho decoy\n' "$FX/ran" > "$(dirname "$GATE")/trunk.sh"
fx_branch decoy develop
fx_on decoy
cp "$(dirname "$GATE")/merge-gate.sh" "$(dirname "$GATE")/trunk.sh" "$WORK/skills/work-issue/tools/"
fx_commit decoy "A gate that names decoy"
fx_pr 5 9 develop
: > "$FAKE_GH_LOG"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -F "trunk.sh" "$OUT" | grep -qw develop || fail "no line names develop and trunk.sh"
expect_no_writes
state_is '.pulls["9"].merged == false'
[ ! -e "$FX/ran" ] || fail "the gate ran the copy's trunk.sh"
exit 0
