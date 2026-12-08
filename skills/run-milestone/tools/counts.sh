#!/usr/bin/env bash
# counts.sh [--file] <milestone>: print the "## Counts" section of a milestone PR's body. It holds a table
# with a row for each issue of the milestone, lowest number first, and a last row of totals:
#   - fail verdicts: the "factory-verdict: fail" lines in comments on the PRs, open or closed, of the issue's branch,
#     issue-<N>-<slug>.
#   - amendments: the acceptance/<N>.<k> tags on origin.
#   - escalations: the comments on the issue whose body starts with "factory-escalation:".
#   - one column for each cause: the "factory-cause:" lines in fail verdict comments. A cause that isn't criterion,
#     test, check, code or tooling counts as other.
# A line counts only from its first byte, and a CR at its end is dropped.
# Below the table, a line for each cause other than code or other that two or more issues share. With --file, each
# such cause gets a queue issue, labelled factory:needs-refinement, whose title names the cause and the milestone
# and whose body links each fail verdict comment with that cause. The body's line "factory-source: run" gives the
# issue's source, as queue.sh reads it. A cause that already has one, open or closed, from an earlier run, gets no
# second: the body's last line, "factory-counts: <cause> milestone <M>", marks it.
#   exit 0  it printed the section
#   exit 1  bad arguments
#   exit 2  a call to GitHub, or git ls-remote of origin, failed; it names the call and prints no section
# Run it in the repo's clone. Runs on macOS's bash 3.2.
set -u
file=""
if [ "${1:-}" = --file ]; then file=1; shift; fi
M="${1:-}"
[ $# = 1 ] && [[ "$M" =~ ^[1-9][0-9]*$ ]] || { echo "usage: counts.sh [--file] <milestone number>" >&2; exit 1; }
R="repos/{owner}/{repo}"
CAUSES="criterion test check code tooling other"

# get <path> <jq>: every page of GET <path>, through <jq>. On failure, it names the call and returns 2.
get() {
  gh api --paginate "$1" --jq "$2" || { echo "counts.sh: GitHub call failed: GET $1" >&2; return 2; }
}

issues="$(get "$R/issues?milestone=$M&state=all&per_page=100" '.[] | select(.pull_request | not) | .number')" \
  || exit 2
issues="$(printf '%s\n' "$issues" | grep -E '^[0-9]+$' | sort -n -u)"
pulls="$(get "$R/pulls?state=all&per_page=100" '.[] | "\(.number) \(.head.ref)"')" || exit 2
tags="$(git ls-remote --tags origin 'refs/tags/acceptance/*')" \
  || { echo "counts.sh: git ls-remote --tags origin failed" >&2; exit 2; }

# issue_facts <issue>: print the issue's facts, one a line, tab-separated: "F <issue> <fail verdict lines>" for each
# comment with a fail verdict on a PR of the issue's branch, "C <issue> <cause> <verdict comment's URL>" for each
# factory-cause line in one, then "E <issue> <escalations>" and "A <issue> <amendments>". It reads pulls and tags.
# On a failed call, it returns 2.
issue_facts() {
  local n="$1" pr out
  for pr in $(awk -v b="issue-$n-" 'index($2, b) == 1 {print $1}' <<<"$pulls"); do
    get "$R/issues/$pr/comments?per_page=100" '.[]
      | ((.body // "") | split("\n") | map(sub("\r$"; ""))) as $l
      | ([$l[] | select(test("^factory-verdict: fail( |$)"))] | length) as $f
      | select($f > 0)
      | (.html_url // "#'"$pr"'") as $u
      | "F\t'"$n"'\t\($f)",
        ($l[] | select(startswith("factory-cause:")) | sub("^factory-cause:"; "") | gsub("^[ \t]+|[ \t]+$"; "")
         | (if . == "criterion" or . == "test" or . == "check" or . == "code" or . == "tooling" then . else "other" end)
         | "C\t'"$n"'\t\(.)\t\($u)")' || return 2
  done
  out="$(get "$R/issues/$n/comments?per_page=100" '[.[] | select((.body // "") | startswith("factory-escalation:"))] | length')" \
    || return 2
  awk -v n="$n" '{s += $1} END {printf "E\t%s\t%d\n", n, s}' <<<"$out"
  awk -v n="$n" '$2 ~ "^refs/tags/acceptance/" n "\\.[0-9]+$" {s++} END {printf "A\t%s\t%d\n", n, s}' <<<"$tags"
}

# shared_causes: from the facts on stdin, print one line for each cause other than code or other that two or more
# issues share: "<cause> <issues>", tab-separated, with the issues as "#12, #13".
shared_causes() {
  awk -F '\t' '$1 == "C" && $3 != "code" && $3 != "other" && !seen[$3 FS $2]++ {
      k[$3]++; list[$3] = list[$3] (k[$3] > 1 ? ", " : "") "#" $2 }
    END { split("criterion test check tooling", c, " "); for (i = 1; i <= 4; i++) if (k[c[i]] > 1) print c[i] "\t" list[c[i]] }'
}

facts=""
for n in $issues; do
  out="$(issue_facts "$n")" || exit 2
  facts="$facts$out
"
done
repeated="$(shared_causes <<<"$facts")"

queue=""
if [ -n "$file" ] && [ -n "$repeated" ]; then
  known="$(get "$R/issues?state=all&per_page=100" '.[] | (.body // "") | split("\n")[] | sub("\r$"; "")
    | select(startswith("factory-counts: "))')" || exit 2
  while IFS="$(printf '\t')" read -r cause list; do
    mark="factory-counts: $cause milestone $M"
    if grep -qxF -- "$mark" <<<"$known"; then continue; fi
    links="$(awk -F '\t' -v c="$cause" '$1 == "C" && $3 == c && !seen[$4]++ {print "- #" $2 ": " $4}' <<<"$facts")"
    body="Fail verdicts in milestone $M named the cause \`$cause\` in $list. A cause that comes up again can become a rule.

$links

factory-source: run
$mark"
    path="$R/issues"
    num="$(gh api "$path" -f title="The cause $cause came up in more than one issue of milestone $M" -f body="$body" \
      -f 'labels[]=factory:needs-refinement' --jq .number)" \
      || { echo "counts.sh: GitHub call failed: POST $path" >&2; exit 2; }
    queue="$queue$cause	#$num
"
  done <<<"$repeated"
fi

echo "## Counts"
echo
awk -F '\t' -v causes="$CAUSES" -v issues="$(printf '%s ' $issues)" '
  $1 == "F" || $1 == "A" || $1 == "E" { v[$2, $1] += $3; t[$1] += $3 }
  $1 == "C" { v[$2, $3]++; t[$3]++ }
  END {
    nc = split(causes, c, " ")
    ni = split(issues, is, " ")
    printf "| Issue | Fail verdicts | Amendments | Escalations |"
    for (j = 1; j <= nc; j++) printf " %s |", c[j]
    printf "\n|---|---|---|---|"
    for (j = 1; j <= nc; j++) printf "---|"
    printf "\n"
    for (i = 1; i <= ni; i++) {
      n = is[i]
      printf "| #%s | %d | %d | %d |", n, v[n, "F"], v[n, "A"], v[n, "E"]
      for (j = 1; j <= nc; j++) printf " %d |", v[n, c[j]]
      printf "\n"
    }
    printf "| Total | %d | %d | %d |", t["F"], t["A"], t["E"]
    for (j = 1; j <= nc; j++) printf " %d |", t[c[j]]
    printf "\n"
  }' <<<"$facts"
if [ -n "$repeated" ]; then
  echo
  while IFS="$(printf '\t')" read -r cause list; do
    num="$(awk -F '\t' -v c="$cause" '$1 == c {print $2}' <<<"$queue")"
    echo "- \`$cause\` came up in $list${num:+: queue issue $num}."
  done <<<"$repeated"
fi
