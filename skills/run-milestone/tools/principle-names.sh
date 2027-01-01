#!/usr/bin/env bash
# principle-names.sh: print the name of each principle skill, one a line, sorted: of the plugin, and of the project
# whose clone it runs in. counts.sh's header says what a principle is.
# Runs on macOS's bash 3.2.
set -u

# principles <skills folder>...: print the name of each principle skill in the folders, one a line, sorted, each
# once. A name is a run of letters, digits, ".", "_" and "-", as a citation can name it.
principles() {
  local dir f name
  for dir in "$@"; do
    [ -d "$dir" ] || continue
    for f in "$dir"/*/SKILL.md; do
      [ -f "$f" ] || continue
      name="$(basename "$(dirname "$f")")"
      [[ "$name" =~ ^[A-Za-z0-9._-]+$ ]] || continue
      awk '{ sub(/\r$/, "") }
        NR == 1 { if ($0 !~ /^---[ \t]*$/) exit; next }
        /^---[ \t]*$/ { exit }
        /^description:/ { d = $0; sub(/^description:[ \t]*/, "", d); sub(/^["'\'']/, "", d); p = (index(d, "Principle:") == 1); exit }
        END { exit !p }' "$f" && echo "$name"
    done
  done | LC_ALL=C sort -u
}
top="$(git rev-parse --show-toplevel 2>/dev/null)" || top=""
plugin_skills="$(cd "$(dirname "$0")/../.." && pwd)"
principles "$plugin_skills" ${top:+"$top/.claude/skills"}
