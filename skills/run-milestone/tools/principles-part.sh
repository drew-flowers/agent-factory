#!/usr/bin/env bash
# principles-part.sh: print the part of counts.sh's section about the principles, after a blank line, from the facts on
# standard input, as issue-facts.sh prints them. NAMES holds what principle-names.sh prints.
# Runs on macOS's bash 3.2.
set -u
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
