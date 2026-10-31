#!/usr/bin/env bash
# Turn approved Aseprite files into Godot SpriteFrames, keeping tags, timing and playback direction.
#   sprites.sh <project-dir> [file.aseprite ...]     (no files = design/canon/*.aseprite)
# Outputs in <project>/art/sprites/: <name>.png (1x sheet), <name>.json, <name>.tres
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/../../godot-csharp/tools/lib.sh"
P="$(abspath "${1:?usage: sprites.sh <project-dir> [file.aseprite ...]}")" || exit 1; shift
[ -f "$P/project.godot" ] || { echo "no project.godot in $P" >&2; exit 1; }
A="$("$HERE/../../aseprite-pixel-art/tools/find-aseprite.sh")" || exit 1
if [ $# -eq 0 ]; then
  for c in "$P"/design/canon/*.aseprite; do [ -e "$c" ] && set -- "$@" "$c"; done
fi
[ $# -gt 0 ] || { echo "no .aseprite files given and none in design/canon/" >&2; exit 1; }
# Hide the art project's previews and source from Godot's importer.
gdignore "$P/out" "$P/design"

D="$P/art/sprites"; mkdir -p "$D"
for f in "$@"; do
  [ -f "$f" ] || { echo "not a file: $f" >&2; exit 1; }
  n="$(basename "$f" .aseprite)"
  timeout 60 "$A" -b "$f" --sheet "$D/$n.png" --sheet-type rows --format json-array --list-tags \
    --data "$D/$n.json" >/dev/null 2>&1 || { echo "Aseprite export failed: $f" >&2; exit 1; }
done

L="$(mktemp)"; trap 'rm -f "$L"' EXIT
timeout 300 "$GODOT" --headless --path "$P" --import > "$L" 2>&1
p="$(log_problems "$L" "$P")"
[ -z "$p" ] || { echo "import problems:"; echo "$p" | head -8 | cut -c1-200; exit 1; }
timeout 120 "$GODOT" --headless --path "$P" --script "$(abspath "$HERE")/sprites.gd" -- res://art/sprites > "$L" 2>&1
ec=$?
grep -E '^SPRITES' "$L"
[ $ec -eq 0 ] || { log_problems "$L" "$P" | head -8 | cut -c1-200; exit 1; }
# Re-import so Godot registers the new .tres files.
timeout 300 "$GODOT" --headless --path "$P" --import > "$L" 2>&1
echo "sprites: $D"
