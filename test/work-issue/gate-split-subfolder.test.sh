#!/usr/bin/env bash
# #717: a part of a split gate in a folder under skills/work-issue/tools is the trunk's copy too. land.sh takes it
# with the gate, and the gate refuses a copy of it that differs.
source "$(dirname "$0")/../lib/factory.sh"
own=skills/work-issue/tools
fx_repo main on
fx_trunk_holds_gate
fx_on main
awk '{ print } /^own=/ { print ". \"$tools/parts/part.sh\""; print "split_part" }' "$ROOT/$own/merge-gate.sh" > "$WORK/$own/merge-gate.sh"
mkdir -p "$WORK/$own/parts"
printf 'split_part() { echo "PART RAN"; }\n' > "$WORK/$own/parts/part.sh"
fx_commit main "Split the gate"
fx_pr 5 9

fx_gate_copy differs >/dev/null
mkdir -p "$FX/differs/$own/parts"
git -C "$ORIGIN" show "main:$own/merge-gate.sh" > "$FX/differs/$own/merge-gate.sh" || fail "setup: the trunk's gate"
printf 'split_part() { :; }\n' > "$FX/differs/$own/parts/part.sh"
! (cd "$WORK" && bash "$FX/differs/$own/merge-gate.sh" 9) > "$OUT" 2>&1 || fail "the gate didn't refuse"
expect_output "$own/parts/part.sh isn't main's copy"

fx_gate_copy land >/dev/null
printf '#!/usr/bin/env bash\nexit 0\n' > "$FX/land/$own/ci-wait.sh"
(cd "$WORK" && bash "$FX/land/$own/land.sh" 9) > "$OUT" 2>&1 || fail "land.sh failed"
expect_line "PART RAN"
state_is '.pulls["9"].merged == true'
exit 0
