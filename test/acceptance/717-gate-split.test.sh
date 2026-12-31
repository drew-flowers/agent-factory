#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #717, criteria 1 to 4: each file that the gate runs is the trunk's copy, when the gate is split into several files.
# "The split trunk" is a trunk whose merge-gate.sh sources part.sh of its folder and calls split_part, which only
# part.sh holds, before it judges the PR. In each case AUTO_MERGE is on, and the PR is risk:low and ready.
# 1. A land.sh that runs from a folder with no part.sh gets the PR merged.
# 2. A gate beside a part.sh that differs from the trunk's refuses, names the file, and writes nothing to GitHub.
# 3. A gate with no part.sh beside it refuses.
# 4. Given a trunk that holds only merge-gate.sh and trunk.sh, a folder that also holds other files merges the PR.
source "$(dirname "$0")/../lib/factory.sh"
own=skills/work-issue/tools
fx_repo main on
fx_save repo

# The split trunk.
fx_trunk_holds_gate
fx_on main
awk '{ print } /^own=/ { print ". \"$tools/part.sh\""; print "split_part" }' "$ROOT/$own/merge-gate.sh" > "$WORK/$own/merge-gate.sh"
[ "$(grep -c '^split_part$' "$WORK/$own/merge-gate.sh")" = 1 ] || fail "setup: the trunk's gate doesn't call split_part once"
printf 'split_part() { echo "PART RAN"; }\n' > "$WORK/$own/part.sh"
fx_commit main "Split the gate"
fx_pr 5 9
fx_save split

# split_folder <name>: a copy of the split trunk's tools in $FX/<name>. Sets DIR.
split_folder() {
  fx_gate_copy "$1" >/dev/null
  DIR="$FX/$1/$own"
  git -C "$ORIGIN" show "main:$own/merge-gate.sh" > "$DIR/merge-gate.sh" || fail "setup: the trunk's gate"
  git -C "$ORIGIN" show "main:$own/part.sh" > "$DIR/part.sh" || fail "setup: the trunk's part.sh"
}

# Criterion 1. The real ci-wait.sh would wait for runs to start, so a fake says that CI passed.
fx_gate_copy land >/dev/null
LAND_DIR="$FX/land/$own"
printf '#!/usr/bin/env bash\nexit 0\n' > "$LAND_DIR/ci-wait.sh"
[ ! -e "$LAND_DIR/part.sh" ] || fail "setup: the folder of land.sh holds part.sh"
STATUS=0
(cd "$WORK" && bash "$LAND_DIR/land.sh" 9) > "$OUT" 2>&1 || STATUS=$?
expect_line "PART RAN"
[ "$(tail -n 1 "$OUT")" = "LAND: MERGED" ] || fail "the last line isn't 'LAND: MERGED'"
expect_status 0
state_is '.pulls["9"].merged == true'

# Criterion 2.
fx_restore split
split_folder differs
echo "# a change" >> "$DIR/part.sh"
: > "$FAKE_GH_LOG"
GATE="$DIR/merge-gate.sh"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -F "$own/part.sh" "$OUT" | grep -qw main || fail "no line names main and $own/part.sh"
expect_no_writes
state_is '.pulls["9"].merged == false'

# Criterion 3.
fx_restore split
split_folder missing
rm "$DIR/part.sh"
GATE="$DIR/merge-gate.sh"
fx_gate 9
expect_status 1
state_is '.pulls["9"].merged == false'

# Criterion 4.
fx_restore repo
fx_trunk_holds_gate
fx_on main
find "$WORK/$own" -type f ! -name merge-gate.sh ! -name trunk.sh -delete
fx_commit main "Keep only merge-gate.sh and trunk.sh"
fx_pr 5 9
[ "$(git -C "$ORIGIN" ls-tree --name-only "main:$own" | tr '\n' ' ')" = "merge-gate.sh trunk.sh " ] \
  || fail "setup: the trunk holds other files"
GATE="$(fx_gate_copy more)"
echo "a note" > "$(dirname "$GATE")/notes.txt"
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
exit 0
