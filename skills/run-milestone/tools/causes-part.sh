#!/usr/bin/env bash
# causes-part.sh <issue numbers> <filed>: print the start of counts.sh's section, its heading, its table and the lines
# of the shared causes, from the facts on standard input, as issue-facts.sh prints them. <issue numbers> is the
# milestone's, lowest first, with a space after each. <filed> is what file-counts.sh prints, or empty, and the line of a
# shared cause names its queue issue. CAUSES holds each cause, and SHARED_CAUSES each cause that gets a line.
# counts.sh's header says what the part holds. Runs on macOS's bash 3.2.
set -u
numbers="$1"
filed="$2"
facts="$(cat)"
repeated="$(awk -F '\t' '$1 == "shared" {print $2 "\t" $3}' <<<"$facts")"

echo "## Counts"
echo
awk -F '\t' -v causes="$CAUSES" -v issues="$numbers" '
  $1 == "criteria" || $1 == "fail" || $1 == "amendments" || $1 == "escalations" { v[$2, $1] += $3; t[$1] += $3 }
  $1 == "cause" { v[$2, $3]++; t[$3]++ }
  END {
    nc = split(causes, c, " ")
    ni = split(issues, is, " ")
    printf "| Issue | Criteria | Fail verdicts | Amendments | Escalations |"
    for (j = 1; j <= nc; j++) printf " %s |", c[j]
    printf "\n|---|---|---|---|---|"
    for (j = 1; j <= nc; j++) printf "---|"
    printf "\n"
    for (i = 1; i <= ni; i++) {
      n = is[i]
      printf "| #%s | %d | %d | %d | %d |", n, v[n, "criteria"], v[n, "fail"], v[n, "amendments"], v[n, "escalations"]
      for (j = 1; j <= nc; j++) printf " %d |", v[n, c[j]]
      printf "\n"
    }
    printf "| Total | %d | %d | %d | %d |", t["criteria"], t["fail"], t["amendments"], t["escalations"]
    for (j = 1; j <= nc; j++) printf " %d |", t[c[j]]
    printf "\n"
  }' <<<"$facts"
if [ -n "$repeated" ]; then
  echo
  while IFS="$(printf '\t')" read -r cause list; do
    num="$(awk -F '\t' -v c="$cause" '$1 == c {print $2}' <<<"$filed")"
    echo "- \`$cause\` came up in $list${num:+: queue issue $num}."
  done <<<"$repeated"
fi
awk -F '\t' -v shared="$SHARED_CAUSES" '$1 == "history" {
    if (!(($3, $2) in seen)) { seen[$3, $2] = 1; k[$3]++; ms[$3] = ms[$3] (k[$3] > 1 ? ", " : "") $2 }
    if (!(($3, $4) in linked)) { linked[$3, $4] = 1; urls[$3] = urls[$3] (urls[$3] == "" ? "" : ", ") $4 } }
  END { n = split(shared, c, " ")
    for (i = 1; i <= n; i++) if (k[c[i]] > 1) lines = lines "- " c[i] ": milestones " ms[c[i]] ": " urls[c[i]] "\n"
    if (lines != "") printf "\n%s", lines }' <<<"$facts"
