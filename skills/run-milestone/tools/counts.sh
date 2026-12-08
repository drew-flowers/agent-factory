#!/usr/bin/env bash
# counts.sh [--file] <milestone>: print the "## Counts" section of a milestone PR's body. It holds a table
# with a row for each issue of the milestone, lowest number first, and a last row of totals:
#   - criteria: the checklist lines, such as "- [ ] ..." or "- [x] ...", in the issue's "## Acceptance criteria"
#     section. The section ends at the next heading of level 1 or 2. Lines in a fenced code block don't count.
#   - product lines: the lines changed, added or deleted, outside ACCEPTANCE_DIR and the paths that match IGNORE_SIZE,
#     summed over the merged PRs of the issue's branch, issue-<N>-<slug>. Both settings come from .factory/config
#     at the top of the clone. An empty or missing setting leaves out nothing.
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
# Then the principles. A principle is a skill whose SKILL.md opens with front matter, between "---" lines,
# whose description starts with "Principle:", in quotes or not: a skill of the plugin, beside run-milestone, or of the
# project, in .claude/skills/ at the top of the clone. Its name is its folder's name.
#   - A table with a row for each principle, by name, and a last row of totals: its citations, the
#     "factory-principle: <name>: ..." lines in the bodies and the comments of the PRs, open or closed, of the
#     issues' branches. A line that names no principle doesn't count.
#   - A line "Escalations that a principle would have settled: <N>": the issues with an escalation and a comment
#     whose body starts with "factory-decision:" and holds a principle's name as a whole word, which no letter, digit,
#     "_" or "-" joins at either end. The decision's "factory-considered:" lines don't count.
#   exit 0  it printed the section
#   exit 1  bad arguments, an unreadable .factory/config, or an IGNORE_SIZE that grep -E can't read
#   exit 2  a call to GitHub, or git ls-remote of origin, failed; it names the call and prints no section
# Run it in the repo's clone. Runs on macOS's bash 3.2.
set -u
file=""
if [ "${1:-}" = --file ]; then file=1; shift; fi
M="${1:-}"
[ $# = 1 ] && [[ "$M" =~ ^[1-9][0-9]*$ ]] || { echo "usage: counts.sh [--file] <milestone number>" >&2; exit 1; }
R="repos/{owner}/{repo}"
CAUSES="criterion test check code tooling other"

# settings <config>: print ACCEPTANCE_DIR and IGNORE_SIZE as the config sets them, each followed by a NUL. The config
# runs in a subshell, so its other names can't change this script's.
settings() {
  (
    unset ACCEPTANCE_DIR IGNORE_SIZE
    eval "$1" > /dev/null 2>&1
    printf '%s\0%s\0' "${ACCEPTANCE_DIR-}" "${IGNORE_SIZE-}"
  )
}
acc=""; ignore=""
top="$(git rev-parse --show-toplevel 2>/dev/null)" || top=""
if [ -n "$top" ] && { [ -e "$top/.factory/config" ] || [ -L "$top/.factory/config" ]; }; then
  config="$(sed $'s/\r$//' "$top/.factory/config")" || { echo "counts.sh: can't read .factory/config" >&2; exit 1; }
  { IFS= read -r -d '' acc; IFS= read -r -d '' ignore; } < <(settings "$config")
fi
while [ "${acc%/}" != "$acc" ]; do acc="${acc%/}"; done
while [ "${acc#./}" != "$acc" ]; do acc="${acc#./}"; done
if [ -n "$ignore" ]; then
  rc=0; grep -qE -- "$ignore" < /dev/null 2> /dev/null || rc=$?
  [ "$rc" != 2 ] || { echo "counts.sh: IGNORE_SIZE in .factory/config isn't a regex that grep -E can read: $ignore" >&2; exit 1; }
fi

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
plugin_skills="$(cd "$(dirname "$0")/../.." && pwd)"
names="$(principles "$plugin_skills" ${top:+"$top/.claude/skills"})"

# get <path> <jq>: every page of GET <path>, through <jq>. On failure, it names the call and returns 2.
get() {
  gh api --paginate "$1" --jq "$2" || { echo "counts.sh: GitHub call failed: GET $1" >&2; return 2; }
}

# milestone_issues: print each issue of the milestone with its criteria, "<issue> <criteria>", tab-separated. The
# criteria are the checklist lines in the issue's "## Acceptance criteria" sections. A heading of level 1 or 2
# starts a section. A fence opens a code block, which the same kind of fence closes. On a failed call, it returns 2.
milestone_issues() {
  get "$R/issues?milestone=$M&state=all&per_page=100" 'def criteria: (. // "") | split("\n") | map(sub("\r$"; ""))
    | reduce .[] as $l ({in: false, fence: null, n: 0};
        ([$l | capture("^ {0,3}(?<f>```|~~~)") | .f] | first) as $f
        | if .fence != null then (if $f == .fence then .fence = null else . end)
          elif $f != null then .fence = $f
          elif ($l | test("^ {0,3}#{1,2}([ \t]|$)")) then .in = ($l | test("^ {0,3}##[ \t]+acceptance criteria[ \t#]*$"; "i"))
          elif .in and ($l | test("^[ \t]*([-*+]|[0-9]+[.)])[ \t]+\\[[ xX]\\]([ \t]|$)")) then .n += 1
          else . end)
    | .n;
    .[] | select(.pull_request | not) | "\(.number)\t\(.body | criteria)"'
}

# cited: print a jq function, cited, that reads a body and prints the name in each of its
# "factory-principle: <name>: ..." lines. Backticks or asterisks around the name are dropped.
cited() {
  printf '%s' 'def cited: (. // "") | split("\n")[] | sub("\r$"; "") | select(startswith("factory-principle:"))
    | sub("^factory-principle:[ \t]*[`*]*"; "") | capture("^(?<n>[A-Za-z0-9._-]+)") | .n; '
}

# pull_citations: print "<head ref> <name>", tab-separated, for each citation in the body of a PR. On a failed call,
# it returns 2.
pull_citations() {
  get "$R/pulls?state=all&per_page=100" "$(cited)"'.[] | .head.ref as $r | .body | cited | "\($r)\t\(.)"'
}

issues="$(milestone_issues)" || exit 2
issues="$(printf '%s\n' "$issues" | grep -E $'^[0-9]+\t[0-9]+$' | sort -n -u)"
pulls="$(get "$R/pulls?state=all&per_page=100" '.[] | "\(.number) \(.head.ref) \(.merged_at != null)"')" || exit 2
cites="$(pull_citations)" || exit 2
tags="$(git ls-remote --tags origin 'refs/tags/acceptance/*')" \
  || { echo "counts.sh: git ls-remote --tags origin failed" >&2; exit 2; }

# issue_facts <issue>: print the issue's facts, one a line, tab-separated: "F <issue> <fail verdict lines>" for each
# comment with a fail verdict on a PR of the issue's branch, "C <issue> <cause> <verdict comment's URL>" for each
# factory-cause line in one, "P <issue> <name>" for each citation in the body or a comment of a PR of the branch,
# then "E <issue> <escalations>", "S <issue> 1" if a principle would have settled an escalation, and
# "A <issue> <amendments>". It reads pulls, cites, names and tags. On a failed call, it returns 2.
# Of the issue's comments, it reads each escalation as an "x" line, and each line of a decision as a "d" line, with
# its tabs as spaces.
issue_facts() {
  local n="$1" pr out rows
  for pr in $(awk -v b="issue-$n-" 'index($2, b) == 1 {print $1}' <<<"$pulls"); do
    get "$R/issues/$pr/comments?per_page=100" "$(cited)"'.[]
      | ((.body // "") | split("\n") | map(sub("\r$"; ""))) as $l
      | ([$l[] | select(test("^factory-verdict: fail( |$)"))] | length) as $f
      | (.html_url // "#'"$pr"'") as $u
      | (select($f > 0)
         | "F\t'"$n"'\t\($f)",
           ($l[] | select(startswith("factory-cause:")) | sub("^factory-cause:"; "") | gsub("^[ \t]+|[ \t]+$"; "")
            | (if . == "criterion" or . == "test" or . == "check" or . == "code" or . == "tooling" then . else "other" end)
            | "C\t'"$n"'\t\(.)\t\($u)")),
        (.body | cited | "P\t'"$n"'\t\(.)")' || return 2
  done
  awk -F '\t' -v b="issue-$n-" -v n="$n" 'index($1, b) == 1 && $2 != "" {printf "P\t%s\t%s\n", n, $2}' <<<"$cites"
  out="$(get "$R/issues/$n/comments?per_page=100" '.[] | (.body // "")
    | if startswith("factory-escalation:") then "x"
      elif startswith("factory-decision:") then
        split("\n")[] | sub("\r$"; "") | select(startswith("factory-considered:") | not) | "d\t\(gsub("\t"; " "))"
      else empty end')" || return 2
  awk -v n="$n" '$0 == "x" {s++} END {printf "E\t%s\t%d\n", n, s}' <<<"$out"
  if grep -qx x <<<"$out" && settled "$out"; then printf 'S\t%s\t1\n' "$n"; fi
  awk -v n="$n" '$2 ~ "^refs/tags/acceptance/" n "\\.[0-9]+$" {s++} END {printf "A\t%s\t%d\n", n, s}' <<<"$tags"
  rows=""
  for pr in $(awk -v b="issue-$n-" 'index($2, b) == 1 && $3 == "true" {print $1}' <<<"$pulls"); do
    out="$(get "$R/pulls/$pr/files?per_page=100" \
      '.[] | "\((.additions // 0) + (.deletions // 0))\t\(.filename // "" | gsub("[\n\r]"; " "))"')" || return 2
    rows="$rows$out
"
  done
  printf 'L\t%s\t%s\n' "$n" "$(product_lines "$rows")"
}

# settled <lines>: whether a "d" line of <lines> holds the name of a principle, one of $names, as a whole word: no
# letter, digit, "_" or "-" joins it at either end.
settled() {
  [ -n "$names" ] || return 1
  NAMES="$names" awk -F '\t' '
    BEGIN { k = split(ENVIRON["NAMES"], w, "\n") }
    function whole(s, name,   i, at, before, after) {
      at = 0
      while ((i = index(substr(s, at + 1), name)) > 0) {
        at += i
        before = at > 1 ? substr(s, at - 1, 1) : ""
        after = substr(s, at + length(name), 1)
        if (before !~ /[A-Za-z0-9_-]/ && after !~ /[A-Za-z0-9_-]/) return 1
      }
      return 0
    }
    $1 == "d" { line = substr($0, 3); for (j = 1; j <= k; j++) if (w[j] != "" && whole(line, w[j])) { found = 1; exit } }
    END { exit !found }' <<<"$1"
}

# product_lines <rows>: the sum of the lines in <rows>, one "<lines changed> <path>" a row, tab-separated, over the
# rows whose path is outside ACCEPTANCE_DIR ($acc) and doesn't match IGNORE_SIZE ($ignore).
product_lines() {
  local rows ignored=""
  rows="$(grep -E $'^[0-9]+\t' <<<"$1")"
  [ -n "$rows" ] || { echo 0; return; }
  if [ -n "$ignore" ]; then ignored="$(cut -f2- <<<"$rows" | grep -nE -- "$ignore" | cut -d: -f1)"; fi
  ACC="$acc" IGNORED="$ignored" awk '
    BEGIN { a = ENVIRON["ACC"]; k = split(ENVIRON["IGNORED"], x, "\n"); for (i = 1; i <= k; i++) skip[x[i]] = 1 }
    NR in skip { next }
    { t = index($0, "\t"); p = substr($0, t + 1) }
    a != "" && (p == a || index(p, a "/") == 1) { next }
    { s += substr($0, 1, t - 1) }
    END { print s + 0 }' <<<"$rows"
}

# shared_causes: from the facts on stdin, print one line for each cause other than code or other that two or more
# issues share: "<cause> <issues>", tab-separated, with the issues as "#12, #13".
shared_causes() {
  awk -F '\t' '$1 == "C" && $3 != "code" && $3 != "other" && !seen[$3 FS $2]++ {
      k[$3]++; list[$3] = list[$3] (k[$3] > 1 ? ", " : "") "#" $2 }
    END { split("criterion test check tooling", c, " "); for (i = 1; i <= 4; i++) if (k[c[i]] > 1) print c[i] "\t" list[c[i]] }'
}

facts=""
numbers=""
while IFS="$(printf '\t')" read -r n k; do
  [ -n "$n" ] || continue
  numbers="$numbers$n "
  out="$(issue_facts "$n" < /dev/null)" || exit 2
  facts="${facts}K	$n	$k
$out
"
done <<<"$issues"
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
awk -F '\t' -v causes="$CAUSES" -v issues="$numbers" '
  $1 == "K" || $1 == "L" || $1 == "F" || $1 == "A" || $1 == "E" { v[$2, $1] += $3; t[$1] += $3 }
  $1 == "C" { v[$2, $3]++; t[$3]++ }
  END {
    nc = split(causes, c, " ")
    ni = split(issues, is, " ")
    printf "| Issue | Criteria | Product lines | Fail verdicts | Amendments | Escalations |"
    for (j = 1; j <= nc; j++) printf " %s |", c[j]
    printf "\n|---|---|---|---|---|---|"
    for (j = 1; j <= nc; j++) printf "---|"
    printf "\n"
    for (i = 1; i <= ni; i++) {
      n = is[i]
      printf "| #%s | %d | %d | %d | %d | %d |", n, v[n, "K"], v[n, "L"], v[n, "F"], v[n, "A"], v[n, "E"]
      for (j = 1; j <= nc; j++) printf " %d |", v[n, c[j]]
      printf "\n"
    }
    printf "| Total | %d | %d | %d | %d | %d |", t["K"], t["L"], t["F"], t["A"], t["E"]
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
echo
NAMES="$names" awk -F '\t' '
  BEGIN { k = split(ENVIRON["NAMES"], w, "\n"); for (j = 1; j <= k; j++) if (w[j] != "") known[w[j]] = 1 }
  $1 == "P" && ($3 in known) { c[$3]++; t++ }
  $1 == "S" { s++ }
  END {
    print "| Principle | Citations |"
    print "|---|---|"
    for (j = 1; j <= k; j++) if (w[j] != "") printf "| %s | %d |\n", w[j], c[w[j]]
    printf "| Total | %d |\n", t
    print ""
    printf "Escalations that a principle would have settled: %d\n", s
  }' <<<"$facts"
