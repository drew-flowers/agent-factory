#!/usr/bin/env bash
# principles-part.sh names: print the name of each principle skill, one a line, sorted: of the plugin, and of the
# project whose clone it runs in. counts.sh's header says what a principle is.
# principles-part.sh table: print the part of counts.sh's section about the principles, after a blank line, from the
# facts on standard input, as counts.sh collects them. NAMES holds what "names" prints.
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
if [ "$1" = names ]; then
  top="$(git rev-parse --show-toplevel 2>/dev/null)" || top=""
  plugin_skills="$(cd "$(dirname "$0")/../.." && pwd)"
  principles "$plugin_skills" ${top:+"$top/.claude/skills"}
else
  echo
  awk -F '\t' '
  BEGIN { k = split(ENVIRON["NAMES"], w, "\n"); for (j = 1; j <= k; j++) if (w[j] != "") known[w[j]] = 1 }
  $1 == "citation" && ($3 in known) { c[$3]++; t++ }
  $1 == "settled" { s++ }
  END {
    print "| Principle | Citations |"
    print "|---|---|"
    for (j = 1; j <= k; j++) if (w[j] != "") printf "| %s | %d |\n", w[j], c[w[j]]
    printf "| Total | %d |\n", t
    print ""
    printf "Escalations that a principle would have settled: %d\n", s
  }'
fi
