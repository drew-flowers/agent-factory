#!/usr/bin/env bash
# Render a scene to frames and a contact sheet. Opens a window: --write-movie gets no frames under --headless.
#   capture.sh <project-dir> [res://scene.tscn] [frames=60] [fps=30]
# Outputs in <project>/out/capture/: f00000000.png ... and contact.png. Exit status: 0 clean, 1 on errors.
set -u
. "$(dirname "$0")/lib.sh"
P="$(abspath "${1:?usage: capture.sh <project-dir> [res://scene.tscn] [frames] [fps]}")" || exit 1
SCENE="${2:-}"; FRAMES="${3:-60}"; FPS="${4:-30}"
PROJ="$(csproj_of "$P")" || exit 1
timeout 300 dotnet build "$PROJ" -v q >/dev/null 2>&1 || { echo "build failed; run check.sh" >&2; exit 1; }

C="$P/out/capture"; rm -rf "$C"; mkdir -p "$C"; gdignore "$P/out"
L="$(mktemp)"; trap 'rm -f "$L"' EXIT
timeout 180 "$GODOT" --path "$P" ${SCENE:+"$SCENE"} --write-movie "$C/f.png" --fixed-fps "$FPS" --quit-after "$FRAMES" > "$L" 2>&1
ec=$?
rm -f "$C/f.wav"
timeout 60 "$GODOT" --headless --script "$SKILL/tools/contact.gd" -- "$C" > /dev/null 2>&1
n="$(ls "$C"/f*.png 2>/dev/null | wc -l)"
echo "capture: $n frames, contact sheet: $C/contact.png"
p="$(log_problems "$L" "$P")"
[ -z "$p" ] || { echo "$p" | head -8 | cut -c1-200; }
[ $ec -eq 0 ] && [ -z "$p" ] && [ "$n" -gt 0 ]
