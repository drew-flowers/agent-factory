#!/usr/bin/env bash
# Build, import, validate scenes, smoke-run scenes, run tests. Gates on logs because Godot exits 0
# on C# exceptions, missing scripts and unknown node types.
#   check.sh <project-dir> [res://extra_scene.tscn ...]
# The main scene is always smoke-run. Exit status: 0 PASS, 1 FAIL.
set -u
. "$(dirname "$0")/lib.sh"
P="$(abspath "${1:?usage: check.sh <project-dir> [res://scene.tscn ...]}")" || exit 1; shift
PROJ="$(csproj_of "$P")" || exit 1
FRAMES="${SMOKE_FRAMES:-60}"
L="$(mktemp)"; trap 'rm -f "$L"' EXIT

fail() { echo "[$1] FAIL"; shift; [ $# -eq 0 ] || printf '%s\n' "$@" | head -8 | cut -c1-200; echo "CHECK: FAIL"; exit 1; }

timeout 300 dotnet build "$PROJ" -v q > "$L" 2>&1 \
  || fail build "$(grep -E ' error ' "$L" | sort -u)"
echo "[build] ok"

timeout 300 "$GODOT" --headless --path "$P" --import > "$L" 2>&1; ec=$?
p="$(log_problems "$L" "$P")"
[ $ec -eq 0 ] && [ -z "$p" ] || fail import "$p"
echo "[import] ok"

timeout 120 "$GODOT" --headless --path "$P" --script "$SKILL/tools/validate.gd" > "$L" 2>&1; ec=$?
p="$(log_problems "$L" "$P"; grep '^PROBLEM' "$L")"
[ $ec -eq 0 ] && [ -z "$p" ] || fail validate "$p"
echo "[validate] ok ($(grep '^VALIDATE' "$L" | sed 's/^VALIDATE: //'))"

for scene in "" "$@"; do
  timeout 120 "$GODOT" --headless --path "$P" ${scene:+"$scene"} --fixed-fps 60 --quit-after "$FRAMES" > "$L" 2>&1; ec=$?
  p="$(log_problems "$L" "$P")"
  [ $ec -eq 0 ] && [ -z "$p" ] || fail "smoke ${scene:-main scene}" "exit=$ec" "$p"
  echo "[smoke] ok (${scene:-main scene}, $FRAMES frames)"
done

if grep -q 'gdUnit4.test.adapter' "$PROJ"; then
  timeout 300 dotnet test "$PROJ" --no-build > "$L" 2>&1 \
    || fail test "$(grep -E '^[[:space:]]+Failed |^Failed!|Method not found|rror MSB' "$L")"
  echo "[test] ok ($(grep -E '^Passed!' "$L" | sed -E 's/.*Passed: +([0-9]+).*/\1 passed/'))"
else
  echo "[test] skipped: no gdUnit4 in $(basename "$PROJ")"
fi
echo "CHECK: PASS"
