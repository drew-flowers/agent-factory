# Sourced by the other tools. Sets SKILL, GODOT, GODOT_VERSION and exports GODOT_BIN for gdUnit4.
VERIFIED_GODOT="4.7.2"

# native path form (E:/x on Git Bash, /x elsewhere): Godot and dotnet are not MSYS programs
abspath() { (cd "$1" && { pwd -W 2>/dev/null || pwd; }); }
SKILL="$(abspath "$(dirname "${BASH_SOURCE[0]}")/..")"

find_godot() {
  if [ -n "${GODOT:-}" ]; then
    [ -f "$GODOT" ] && { echo "$GODOT"; return 0; }
    echo "GODOT is set but not a file: $GODOT" >&2; return 1
  fi
  command -v godot-mono 2>/dev/null && return 0
  command -v godot 2>/dev/null && return 0
  local found=()
  for d in c d e f g h; do
    for p in "/$d/Program Files/Godot"/Godot_v*_mono_win64_console.exe \
             "/$d/Program Files/Godot"/*/Godot_v*_mono_win64_console.exe; do
      [ -f "$p" ] && found+=("$p")
    done
  done
  for p in /Applications/Godot_mono.app/Contents/MacOS/Godot; do [ -f "$p" ] && found+=("$p"); done
  if [ ${#found[@]} -gt 0 ]; then printf '%s\n' "${found[@]}" | sort -V | tail -1; return 0; fi
  echo "Godot .NET build not found. Set GODOT=/path/to/Godot_v*_mono_*_console.exe" >&2
  return 1
}

GODOT="$(find_godot)" || exit 1
command -v cygpath >/dev/null 2>&1 && GODOT="$(cygpath -m "$GODOT")"
export GODOT_BIN="$GODOT"
GODOT_VERSION="$(timeout 30 "$GODOT" --version 2>/dev/null | tr -d '\r' | tail -1)"
case "$GODOT_VERSION" in
  *.mono.*) ;;
  *) echo "$GODOT is not a .NET build (version: ${GODOT_VERSION:-unknown}). C# needs the .NET build." >&2; exit 1 ;;
esac
GODOT_SEMVER="$(echo "$GODOT_VERSION" | sed -E 's/^([0-9]+\.[0-9]+(\.[0-9]+)?)\..*$/\1/')"
if [ "$GODOT_SEMVER" != "$VERIFIED_GODOT" ]; then
  echo "note: this skill was verified on Godot $VERIFIED_GODOT; running $GODOT_SEMVER. Treat references/godot-notes.md as unverified here." >&2
fi

# The project's C# project file. Named explicitly because the editor adds a .sln beside it,
# and `dotnet build <dir>` refuses a directory with both.
csproj_of() {
  local f=("$1"/*.csproj)
  [ -f "${f[0]}" ] || { echo "no .csproj in $1" >&2; return 1; }
  echo "${f[0]}"
}

# Hide generated files from Godot's importer.
gdignore() { for d in "$@"; do [ -d "$d" ] && : > "$d/.gdignore"; done; }

# Drop stdin lines that are known-harmless or match the project's check-ignore.txt ($1 is the project).
drop_ignored() {
  local ignore; ignore="$(mktemp)"
  echo 'Unable to start the timer because' > "$ignore"
  [ -f "${1:-}/check-ignore.txt" ] && grep -vE '^[[:space:]]*(#|$)' "$1/check-ignore.txt" >> "$ignore"
  grep -vEf "$ignore"
  rm -f "$ignore"
}

# Print the log's engine ERROR/WARNING lines, minus ignored ones.
log_problems() {
  grep -E '^(ERROR|SCRIPT ERROR|USER ERROR|WARNING|USER WARNING|SCRIPT WARNING):?' "$1" | drop_ignored "${2:-}"
}
