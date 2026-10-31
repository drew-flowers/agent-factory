#!/usr/bin/env bash
# Search the C# API docs that shipped with the installed Godot, so names match this exact version.
#   api.sh <pattern>     e.g. api.sh Node2D.GlobalPosition    api.sh 'Tween\.TweenProperty'
set -u
. "$(dirname "$0")/lib.sh"
X="$(dirname "$GODOT")/GodotSharp/Api/Release/GodotSharp.xml"
[ -f "$X" ] || { echo "no API docs at $X" >&2; exit 1; }
grep -E -A"${API_LINES:-6}" "<member name=\"[TPMFE]:Godot\.[^\"]*${1:?usage: api.sh <pattern>}" "$X" \
  | sed -E 's/<see cref="[A-Z]:Godot\.([^"(]*)[^"]*"\/>/\1/g; s/<\/?(para|summary|b|c)>//g; s/^[[:space:]]+//' \
  | head -"${API_MAX:-60}"
