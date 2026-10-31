#!/usr/bin/env bash
# Print the path to the Aseprite executable. $ASEPRITE wins; otherwise PATH, then common install locations.
if [ -n "${ASEPRITE:-}" ]; then
  [ -f "$ASEPRITE" ] && { echo "$ASEPRITE"; exit 0; }
  echo "ASEPRITE is set but not a file: $ASEPRITE" >&2; exit 1
fi
command -v aseprite 2>/dev/null && exit 0
candidates=(
  "/Applications/Aseprite.app/Contents/MacOS/aseprite"
  "$HOME/Library/Application Support/Steam/steamapps/common/Aseprite/Aseprite.app/Contents/MacOS/aseprite"
  "$HOME/.steam/steam/steamapps/common/Aseprite/aseprite"
  "$HOME/.local/share/Steam/steamapps/common/Aseprite/aseprite"
)
for d in c d e f g h; do
  candidates+=("/$d/Program Files/Aseprite/Aseprite.exe"
               "/$d/Program Files (x86)/Steam/steamapps/common/Aseprite/Aseprite.exe"
               "/$d/SteamLibrary/steamapps/common/Aseprite/Aseprite.exe")
done
for p in "${candidates[@]}"; do [ -f "$p" ] && { echo "$p"; exit 0; }; done
echo "Aseprite not found. Set ASEPRITE=/path/to/aseprite" >&2
exit 1
