#!/usr/bin/env bash
# counts.sh [--file] <milestone>: print the "## Counts" section of a milestone PR's body. It holds a table
# with a row for each issue of the milestone, lowest number first, and a last row of totals:
#   - criteria: the checklist lines, such as "- [ ] ..." or "- [x] ...", in the issue's "## Acceptance criteria"
#     section. The section ends at the next heading of level 1 or 2. Lines in a fenced code block don't count.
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
# Then, for each cause other than code or other that a fail verdict names in two or more of the last 3 milestones, the
# milestone and the 2 before it, those from milestone 1 on, a line "- <cause>: milestones <numbers>: <URLs>", with the
# numbers of those milestones in order and a URL for each fail verdict comment with the cause in them. It files no
# issue, with or without --file (ADR 0063, ADR 0066).
# Then a line "Escalations: <N>": the escalations of the milestone's issues. Below it, a list item for each, in order of
# issue number, then in the order of the comments: its issue, its quote and its comment's URL, then the quote and the
# URL of the decision that answers it, or "no decision". The decision that answers an escalation is the newest comment
# on its issue whose body starts with "factory-decision:", after the escalation and before the next escalation. The
# quote of an escalation or a decision is its first line without its mark. When that line holds only the mark, the quote
# is the first line after it that isn't blank.
# Then the principles. A principle is a skill whose SKILL.md opens with front matter, between "---" lines,
# whose description starts with "Principle:", in quotes or not: a skill of the plugin, beside run-milestone, or of the
# project, in .claude/skills/ at the top of the clone. Its name is its folder's name.
#   - A table with a row for each principle, by name, and a last row of totals: its citations, the
#     "factory-principle: <name>: ..." lines in the bodies and the comments of the PRs, open or closed, of the
#     issues' branches. A line that names no principle doesn't count.
#   - A line "Escalations that a principle would have settled: <N>": the issues with an escalation and a comment
#     whose body starts with "factory-decision:" and holds a principle's name as a whole word, which no letter, digit,
#     "_" or "-" joins at either end. The decision's "factory-considered:" lines don't count.
#   - A line "Decisions that no principle covers: <N>": the comments on the milestone's issues whose body starts with
#     "factory-decision:" and holds no principle's name, as the line above reads one. Below it, if N is above 0, a list
#     item for each such decision: its issue, its quote, its comment's URL and the quote of the escalation that it
#     answers, or "no escalation", in order of issue number, then in the order of the comments. The escalation that a
#     decision answers is the newest escalation before it on its issue. With --file, the decisions get one queue issue,
#     labelled factory:needs-refinement, whose title names the milestone and whose body quotes each decision with its
#     URL and the quote of the escalation that it answers. It says that a principle or a rule needs two decisions of one
#     kind, and a fix for tooling needs one. Its body has the line "factory-source: run". A milestone that already has
#     one, open or closed, gets no second: the body's last line, "factory-counts: decisions milestone <M>", marks it.
# Then a line "Narrowed criteria: <N>": the "factory-criterion-narrowed:" lines in the bodies of the PRs, open or
# closed, of the milestone's issues' branches. Below it, a list item for each, in order of issue number, then of PR
# number, then of the lines in the body: its issue, the text after the mark, and its PR's URL. A line counts only from
# its first byte, and a CR at its end is dropped.
# Last, when a comment on an issue of the milestone starts with "factory-usage:", a part "### Usage": a list item for
# each issue, lowest number first, then "coordination" and "total". Each holds, for each model, the input, cache write,
# cache read and output tokens, which are the sums of the matching lines of the comments, as usage.sh prints them, and
# the model's dollars at the list prices in ../prices, beside this script, or "unknown" when the file doesn't list the
# model. An issue's item sums each role except coordination, and gives its fail verdicts, as the table counts them. A
# line that usage.sh doesn't print adds nothing. An issue with no readable usage gets "#<N>: usage unknown". An item
# ends with its dollars, with "at least" before them when a model is unknown. With no such comment, there is no part.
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
top="$(git rev-parse --show-toplevel 2>/dev/null)" || top=""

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

# narrowed_lines <issue numbers>: print "<issue>\t<PR number>\t<line number>\t<text>\t<URL>" for each
# "factory-criterion-narrowed:" line, in the body of a PR of the branch of one of the issues, as the section reads
# them. The text has its tabs as spaces, and no spaces at its ends. On a failed call, it returns 2.
narrowed_lines() {
  local lines
  lines="$(get "$R/pulls?state=all&per_page=100" '.[] | .number as $p | (.html_url // "#\($p)") as $u
    | .head.ref as $r | ((.body // "") | split("\n") | map(sub("\r$"; "")) | to_entries[])
    | select(.value | startswith("factory-criterion-narrowed:"))
    | "\($r)\t\($p)\t\(.key)\t\(.value | ltrimstr("factory-criterion-narrowed:") | gsub("\t"; " ") | gsub("^ +| +$"; ""))\t\($u)"')" || return 2
  awk -F '\t' -v nums="$1" 'BEGIN { split(nums, a, " "); for (i in a) want[a[i]] = 1 }
      match($1, /^issue-[0-9]+-/) { n = substr($1, 7, RLENGTH - 7); if (n in want) printf "%s\t%s\t%s\t%s\t%s\n", n, $2, $3, $4, $5 }' <<<"$lines" \
    | LC_ALL=C sort -t "$(printf '\t')" -k1,1n -k2,2n -k3,3n
}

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
pulls="$(get "$R/pulls?state=all&per_page=100" '.[] | "\(.number) \(.head.ref)"')" || exit 2
cites="$(pull_citations)" || exit 2
tags="$(git ls-remote --tags origin 'refs/tags/acceptance/*')" \
  || { echo "counts.sh: git ls-remote --tags origin failed" >&2; exit 2; }

# pr_comment_facts <issue>: print the facts that the comments of the PRs of the issue's branch give: "F", "C" and "P"
# lines, as issue_facts lists them. On a failed call, it returns 2.
pr_comment_facts() {
  local n="$1" pr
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
}

# issue_facts <issue>: print the issue's facts, one a line, tab-separated: "V <issue>" for each comment that starts with
# "factory-usage:", and "U <issue> <line>" for each of its lines, with its tabs as spaces; "F <issue> <fail verdict lines>" for each
# comment with a fail verdict on a PR of the issue's branch, "C <issue> <cause> <verdict comment's URL>" for each
# factory-cause line in one, "P <issue> <name>" for each citation in the body or a comment of a PR of the branch,
# then the facts that decided prints, and "A <issue> <amendments>". It reads pulls, cites, names and tags. On a failed
# call, it returns 2.
# Of the issue's comments, it reads each escalation as an "x <comment's URL> <quote>" line, and each decision as a
# "u <comment's URL> <quote>" line, then a "d <c or -> <line>" line for each of its lines, with its tabs as spaces: c
# marks a "factory-considered:" line. A comment's quote is the rest of its first line after its mark, or the first
# line after it that isn't blank when the rest is blank. The quote has its tabs as spaces, and no CR or spaces at its
# ends.
issue_facts() {
  local n="$1" out
  pr_comment_facts "$n" || return 2
  awk -F '\t' -v b="issue-$n-" -v n="$n" 'index($1, b) == 1 && $2 != "" {printf "P\t%s\t%s\n", n, $2}' <<<"$cites"
  out="$(get "$R/issues/$n/comments?per_page=100" 'def quote($mark): split("\n") | map(sub("\r$"; "") | gsub("\t"; " "))
      | ([(.[0] | ltrimstr($mark)), .[1:][]] | map(gsub("^ +| +$"; "")))
      | if .[0] != "" then .[0] else ([.[1:][] | select(. != "")] | first // "") end;
    .[] | (.body // "") as $b | (.html_url // "") as $u
    | if ($b | startswith("factory-escalation:")) then "x\t\($u)\t\($b | quote("factory-escalation:"))"
      elif ($b | startswith("factory-decision:")) then
        "u\t\($u)\t\($b | quote("factory-decision:"))",
        ($b | sub("[\r\n]+$"; "") | split("\n")[] | sub("\r$"; "") | gsub("\t"; " ")
         | "d\t\(if startswith("factory-considered:") then "c" else "-" end)\t\(.)")
      elif ($b | startswith("factory-usage:")) then
        "V",
        ($b | split("\n") | map(sub("\r$"; "") | gsub("\t"; " ")) | .[0] |= ltrimstr("factory-usage:")
         | .[] | select(test("[^ ]")) | "U\t\(.)")
      else empty end')" || return 2
  decided "$n" "$out"
  awk -F '\t' -v n="$n" '$1 == "V" {print "V\t" n} $1 == "U" {print "U\t" n "\t" $2}' <<<"$out"
  awk -v n="$n" '$2 ~ "^refs/tags/acceptance/" n "\\.[0-9]+$" {s++} END {printf "A\t%s\t%d\n", n, s}' <<<"$tags"
}

# decided <issue> <lines>: from the issue's comments, as issue_facts reads them, print the facts of its escalations
# and its decisions. The decision that answers an escalation is the newest decision after it and before the next
# escalation. The escalation that a decision answers is the newest escalation before it. First "E <issue>
# <escalations>". Then, for each escalation, "X <issue> <escalation's URL> <its quote> <decision's URL> <decision's
# quote>", with the last two empty when no decision answers it. A decision names a principle when a line of it, other
# than a "factory-considered:" line, holds the name of a principle, one of $names, as a whole word: no letter, digit,
# "_" or "-" joins it at either end. For each decision that names none, "Q <issue> <k> <comment's URL> <its quote>
# <the quote of the escalation that it answers, or nothing>", then "L <issue> <k> <line>" for each of its lines,
# where k counts the issue's decisions from 1. Then "S <issue> 1" if the issue has an escalation and a decision that
# names a principle.
decided() {
  NAMES="$names" awk -F '\t' -v n="$1" '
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
    function principled(s,   j) { for (j = 1; j <= k; j++) if (w[j] != "" && whole(s, w[j])) return 1; return 0 }
    function flush(   i) {
      if (!open) return
      open = 0
      if (named) { settled = 1; return }
      printf "Q\t%s\t%d\t%s\t%s\t%s\n", n, q, url, quote, asked
      for (i = 1; i <= nl; i++) printf "L\t%s\t%d\t%s\n", n, q, line[i]
    }
    $1 == "x" { flush(); e++; xurl[e] = $2; xq[e] = $3; asked = $3; next }
    $1 == "u" { flush(); open = 1; q++; url = $2; quote = $3; named = 0; nl = 0; if (e) { aurl[e] = $2; aq[e] = $3 }
      next }
    $1 == "d" { line[++nl] = substr($0, 5); if ($2 != "c" && principled(line[nl])) named = 1 }
    END {
      flush()
      printf "E\t%s\t%d\n", n, e
      for (i = 1; i <= e; i++) printf "X\t%s\t%s\t%s\t%s\t%s\n", n, xurl[i], xq[i], aurl[i], aq[i]
      if (e && settled) printf "S\t%s\t1\n", n
    }' <<<"$2"
}

# shared_causes: from the facts on stdin, print one line for each cause other than code or other that two or more
# issues share: "<cause> <issues>", tab-separated, with the issues as "#12, #13".
shared_causes() {
  awk -F '\t' '$1 == "C" && $3 != "code" && $3 != "other" && !seen[$3 FS $2]++ {
      k[$3]++; list[$3] = list[$3] (k[$3] > 1 ? ", " : "") "#" $2 }
    END { split("criterion test check tooling", c, " "); for (i = 1; i <= 4; i++) if (k[c[i]] > 1) print c[i] "\t" list[c[i]] }'
}

# history_facts: print "H <milestone> <cause> <verdict comment's URL>", tab-separated, for each fail verdict cause of
# the last 3 milestones, the current one and the 2 before it, from milestone 1 on, in order of milestone number. The
# current milestone's come from $facts. On a failed call, it returns 2.
history_facts() {
  local m n out first=$((M > 2 ? M - 2 : 1))
  m=$first
  while [ "$m" -lt "$M" ]; do
    out="$(get "$R/issues?milestone=$m&state=all&per_page=100" '.[] | select(.pull_request | not) | .number')" || return 2
    for n in $out; do
      pr_comment_facts "$n" | awk -F '\t' -v m="$m" '$1 == "C" { print "H\t" m "\t" $3 "\t" $4 }'
      [ "${PIPESTATUS[0]}" = 0 ] || return 2
    done
    m=$((m + 1))
  done
  awk -F '\t' -v m="$M" '$1 == "C" { print "H\t" m "\t" $3 "\t" $4 }' <<<"$facts"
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
history="$(history_facts)" || exit 2
answers='function answers(q) { return q == "" ? "no escalation" : "answers: " q }'
decisions="$(awk -F '\t' "$answers"' $1 == "Q" {print "- #" $2 ": " $5 " (" $4 "), " answers($6)}' <<<"$facts")"
escalations="$(awk -F '\t' '$1 == "X" {
  print "- #" $2 ": " $4 " (" $3 "), " ($5 == "" ? "no decision" : "answered: " $6 " (" $5 ")") }' <<<"$facts")"

queue=""
decisions_queue=""
if [ -n "$file" ] && { [ -n "$repeated" ] || [ -n "$decisions" ]; }; then
  known="$(get "$R/issues?state=all&per_page=100" '.[] | (.body // "") | split("\n")[] | sub("\r$"; "")
    | select(startswith("factory-counts: "))')" || exit 2
fi
if [ -n "$file" ] && [ -n "$repeated" ]; then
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
mark="factory-counts: decisions milestone $M"
if [ -n "$file" ] && [ -n "$decisions" ] && ! grep -qxF -- "$mark" <<<"$known"; then
  quotes="$(awk -F '\t' "$answers"' $1 == "Q" { if (q++) print ""; print "- #" $2 ": " $4 ", " answers($6); print "" }
    $1 == "L" { l = substr($0, length($1 FS $2 FS $3 FS) + 1); print (l == "" ? "  >" : "  > " l) }' <<<"$facts")"
  body="These decisions of the owner in milestone $M name no principle. Each quote gives the first line of the \
escalation that its decision answers. Decisions of one kind can become a principle, a rule or a fix for tooling. A \
principle or a rule needs two decisions of one kind, and a fix for tooling needs one.

$quotes

factory-source: run
$mark"
  path="$R/issues"
  num="$(gh api "$path" -f title="Decisions that no principle covers in milestone $M" -f body="$body" \
    -f 'labels[]=factory:needs-refinement' --jq .number)" \
    || { echo "counts.sh: GitHub call failed: POST $path" >&2; exit 2; }
  decisions_queue="#$num"
fi

echo "## Counts"
echo
awk -F '\t' -v causes="$CAUSES" -v issues="$numbers" '
  $1 == "K" || $1 == "F" || $1 == "A" || $1 == "E" { v[$2, $1] += $3; t[$1] += $3 }
  $1 == "C" { v[$2, $3]++; t[$3]++ }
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
      printf "| #%s | %d | %d | %d | %d |", n, v[n, "K"], v[n, "F"], v[n, "A"], v[n, "E"]
      for (j = 1; j <= nc; j++) printf " %d |", v[n, c[j]]
      printf "\n"
    }
    printf "| Total | %d | %d | %d | %d |", t["K"], t["F"], t["A"], t["E"]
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
awk -F '\t' '$1 == "H" && $3 != "code" && $3 != "other" {
    if (!(($3, $2) in seen)) { seen[$3, $2] = 1; k[$3]++; ms[$3] = ms[$3] (k[$3] > 1 ? ", " : "") $2 }
    if (!(($3, $4) in linked)) { linked[$3, $4] = 1; urls[$3] = urls[$3] (urls[$3] == "" ? "" : ", ") $4 } }
  END { n = split("criterion test check tooling", c, " ")
    for (i = 1; i <= n; i++) if (k[c[i]] > 1) lines = lines "- " c[i] ": milestones " ms[c[i]] ": " urls[c[i]] "\n"
    if (lines != "") printf "\n%s", lines }' <<<"$history"
echo
echo "Escalations: $(grep -c . <<<"$escalations")"
if [ -n "$escalations" ]; then echo; printf '%s\n' "$escalations"; fi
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
echo
echo "Decisions that no principle covers: $(grep -c . <<<"$decisions")"
if [ -n "$decisions" ]; then
  echo
  printf '%s\n' "$decisions"
  if [ -n "$decisions_queue" ]; then echo; echo "Queue issue $decisions_queue quotes them."; fi
fi

narrowed="$(narrowed_lines "$numbers")" || exit 2
echo
echo "Narrowed criteria: $(grep -c . <<<"$narrowed")"
if [ -n "$narrowed" ]; then
  echo
  awk -F '\t' '{ print "- #" $1 ": " $4 " (" $5 ")" }' <<<"$narrowed"
fi

if grep -q '^V' <<<"$facts"; then
  prices=""
  if [ -r "$plugin_skills/run-milestone/prices" ]; then
    prices="$(awk '{ sub(/\r$/, ""); n = split($0, f, " ") }
      n == 2 && f[1] == "date:" && f[2] ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ { print "D\t" f[2] }
      n == 5 && f[2] ~ /^input=[0-9]+(\.[0-9]+)?$/ && f[3] ~ /^cache_write=[0-9]+(\.[0-9]+)?$/ \
        && f[4] ~ /^cache_read=[0-9]+(\.[0-9]+)?$/ && f[5] ~ /^output=[0-9]+(\.[0-9]+)?$/ {
          print "M\t" f[1] "\t" substr(f[2], 7) "\t" substr(f[3], 13) "\t" substr(f[4], 12) "\t" substr(f[5], 8) }' \
      "$plugin_skills/run-milestone/prices")"
  fi
  echo
  echo "### Usage"
  echo
  awk -F '\t' -v issues="$numbers" '
    function readable(s) { return s ~ /^[0-9]+$/ && length(s) <= 15 }
    function add(scope, model,   i) {
      if (!((scope, model) in seen)) { seen[scope, model] = 1; models[scope] = models[scope] model "\n" }
      for (i = 1; i <= 4; i++) tok[scope, model, i] += v[i]
    }
    # line(scope): the models of the scope, sorted, each with its tokens and its dollars. Sets sum and unlisted.
    function line(scope,   k, list, i, j, t, m, d, out) {
      k = split(models[scope], list, "\n")
      for (i = 2; i < k; i++) { t = list[i]; for (j = i - 1; j >= 1 && list[j] > t; j--) list[j + 1] = list[j]; list[j + 1] = t }
      sum = 0; unlisted = 0; out = ""
      for (i = 1; i < k; i++) {
        m = list[i]
        out = out (out == "" ? "" : ", ") sprintf("%s input=%.0f cache_write=%.0f cache_read=%.0f output=%.0f", m,
          tok[scope, m, 1], tok[scope, m, 2], tok[scope, m, 3], tok[scope, m, 4])
        if (m in pin) {
          d = (tok[scope, m, 1] * pin[m] + tok[scope, m, 2] * pcw[m] + tok[scope, m, 3] * pcr[m] + tok[scope, m, 4] * pout[m]) / 1000000
          sum += d
          out = out sprintf(" $%.2f", d)
        } else { unlisted = 1; out = out " unknown" }
      }
      return out
    }
    function dollars() { return (unlisted ? "at least " : "") sprintf("$%.2f", sum) }
    $1 == "D" { date = $2 }
    $1 == "M" { pin[$2] = $3; pcw[$2] = $4; pcr[$2] = $5; pout[$2] = $6 }
    $1 == "F" { fails[$2] += $3; tf += $3 }
    $1 == "U" {
      n = split($3, f, " ")
      if (n == 3 && f[2] == "usage:" && f[3] == "unknown") { if (f[1] != "coordination") partial[$2]++; next }
      if (n != 6 || f[1] !~ /^[A-Za-z][A-Za-z0-9_-]*$/ || f[3] !~ /^input=/ || f[4] !~ /^cache_write=/ \
        || f[5] !~ /^cache_read=/ || f[6] !~ /^output=/) next
      v[1] = substr(f[3], 7); v[2] = substr(f[4], 13); v[3] = substr(f[5], 12); v[4] = substr(f[6], 8)
      for (i = 1; i <= 4; i++) if (!readable(v[i])) next
      for (i = 1; i <= 4; i++) v[i] += 0
      if (f[1] == "coordination") { add("coordination", f[2]); coord = 1 }
      else { add("#" $2, f[2]); has[$2] = 1 }
      add("total", f[2]); any = 1
    }
    END {
      if (date != "") printf "Dollars are estimates at the list prices of %s, from skills/run-milestone/prices.\n\n", date
      ni = split(issues, is, " ")
      for (i = 1; i <= ni; i++) {
        n = is[i]
        if (!has[n]) { printf "- #%s: usage unknown\n", n; continue }
        s = line("#" n)
        printf "- #%s: %s; fail verdicts %d%s; %s\n", n, s, fails[n], (partial[n] ? "; some usage unknown" : ""), dollars()
      }
      if (coord) { s = line("coordination"); printf "- coordination: %s; %s\n", s, dollars() }
      else print "- coordination: usage unknown"
      if (any) { s = line("total"); printf "- total: %s; fail verdicts %d; %s\n", s, tf, dollars() }
      else print "- total: usage unknown"
    }' <<<"$prices
$facts"
fi
