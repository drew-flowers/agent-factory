#!/usr/bin/env bash
# Render a project's assets, then a contact sheet of canon + this run.
#   build.sh <project-dir> [asset ...]     (no assets = every assets/*.lua)
# Outputs per asset in <project>/out/: <name>.aseprite, <name>.gif, <name>_sheet_x8.png
# plus out/contact_x6.png. Exit status: 0 PASS/WARN, 1 if any asset FAILs or errors.
set -u
# native path form (E:/x on Git Bash, /x elsewhere): Aseprite is not an MSYS program
abspath() { (cd "$1" && { pwd -W 2>/dev/null || pwd; }); }
SKILL="$(abspath "$(dirname "$0")/..")"
PROJECT="$(abspath "${1:?usage: build.sh <project-dir> [asset ...]}")" || exit 1; shift
A="$("$SKILL/tools/find-aseprite.sh")" || exit 1
[ -f "$PROJECT/design/style.lua" ] || { echo "missing $PROJECT/design/style.lua (see templates/)" >&2; exit 1; }
if [ $# -eq 0 ]; then
  set -- $(cd "$PROJECT/assets" && ls *.lua 2>/dev/null | sed 's/\.lua$//')
fi
mkdir -p "$PROJECT/out"

fail=0; rendered=()
for n in "$@"; do
  rm -f "$PROJECT/out/$n.aseprite"
  log="$(timeout 120 "$A" -b --script-param skill="$SKILL" --script-param project="$PROJECT" \
         --script-param asset="$n" --script "$SKILL/tools/render.lua" 2>&1)"
  echo "$log" | grep -v '^STATUS:'
  if ! grep -q '^STATUS: \(PASS\|WARN\)' <<<"$log" || [ ! -f "$PROJECT/out/$n.aseprite" ]; then
    echo "!! $n failed"; fail=1; continue
  fi
  timeout 60 "$A" -b "$PROJECT/out/$n.aseprite" --scale 8 --sheet "$PROJECT/out/${n}_sheet_x8.png" \
    --sheet-type horizontal >/dev/null 2>&1
  rendered+=("$PROJECT/out/$n.aseprite")
done

canon=()
for c in "$PROJECT"/design/canon/*.aseprite; do [ -e "$c" ] && canon+=("$c"); done
files="$(IFS=';'; echo "${canon[*]-}${canon[*]+;}${rendered[*]-}")"
if [ -n "$files" ]; then
  timeout 120 "$A" -b --script-param files="$files" --script-param split="${#canon[@]}" \
    --script-param scale=6 --script-param out="$PROJECT/out/contact_x6.png" \
    --script "$SKILL/tools/contact.lua" 2>&1
  echo "contact sheet: $PROJECT/out/contact_x6.png  (${#canon[@]} canon rows above the divider)"
fi
exit $fail
