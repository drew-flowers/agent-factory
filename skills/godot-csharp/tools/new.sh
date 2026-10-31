#!/usr/bin/env bash
# Create a 2D C# Godot project from templates/, pinned to the installed Godot version.
#   new.sh <project-dir> <Name>     (Name must be a valid C# identifier)
set -eu
. "$(dirname "$0")/lib.sh"
DIR="${1:?usage: new.sh <project-dir> <Name>}"; NAME="${2:?usage: new.sh <project-dir> <Name>}"
[[ "$NAME" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || { echo "Name must be a C# identifier: $NAME" >&2; exit 1; }
[ ! -e "$DIR/project.godot" ] || { echo "already a Godot project: $DIR" >&2; exit 1; }
mkdir -p "$DIR/scenes" "$DIR/src" "$DIR/test"
T="$SKILL/templates"
fill() { sed -e "s/__NAME__/$NAME/g" -e "s/__GODOT_VERSION__/$GODOT_SEMVER/g" "$T/$1" > "$DIR/$2"; }
fill project.godot project.godot
fill game.csproj "$NAME.csproj"
fill gitignore .gitignore
fill editorconfig .editorconfig
fill main.tscn scenes/main.tscn
fill Main.cs src/Main.cs
fill MainTest.cs test/MainTest.cs
[ -e "$DIR/CLAUDE.md" ] || fill CLAUDE.md CLAUDE.md
echo "created $NAME in $DIR on Godot $GODOT_SEMVER"
