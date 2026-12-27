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
#     test, check, code, copy or tooling counts as other.
# A line counts only from its first byte, and a CR at its end is dropped.
# counts.sh prints the table. Each later part comes from a script beside it: escalations-part.sh, principles-part.sh,
# narrowed-part.sh, escapes-part.sh and usage-part.sh.
# Below the table, a line for each cause other than code, copy or other that two or more issues share. With --file,
# file-counts.sh, beside this script, files their queue issues, as its header says, and the line names its issue.
# Then, for each cause other than code, copy or other that a fail verdict names in two or more of the last 3
# milestones, the milestone and the 2 before it, those from milestone 1 on, a line
# "- <cause>: milestones <numbers>: <URLs>", with the numbers of those milestones in order and a URL for each fail
# verdict comment with the cause in them. It files no issue, with or without --file.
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
#     decision answers is the newest escalation before it on its issue. With --file, file-counts.sh files
#     one queue issue for them, as its header says.
# Then a line "Narrowed criteria: <N>": the "factory-criterion-narrowed:" lines in the bodies of the PRs, open or
# closed, of the milestone's issues' branches. Below it, a list item for each, in order of issue number, then of PR
# number, then of the lines in the body: its issue, the text after the mark, and its PR's URL. A line counts only from
# its first byte, and a CR at its end is dropped.
# Then a line "Verifier escapes: <N> (pass: <a>, <b> not noted. human: <c>, <d> not noted)": the escape lines of each
# issue of the repo with the label type:bug, in any state, in a milestone or in none. An escape line is a line
# "factory-escape: #<PR> <commit> verdict=<pass|human> noted=<yes|no> breaks=#<issue>", with a commit id of 40
# characters and only white space after it, in the issue's "## Escape" section, outside a code block. Below it, a list
# item for each, in order of issue number, then of the lines in the body: the bug, the PR, the verdict, whether it was
# noted, the broken issue and the bug's URL.
# Last, as usage-part.sh prints it, when a comment on an issue of the milestone starts with "factory-usage:", a part "### Usage": a list item for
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
CAUSES="criterion test check code copy tooling other"
SHARED_CAUSES="criterion test check tooling"
here="$(dirname "${BASH_SOURCE[0]}")"
source "$here/github-read.sh"
names="$(bash "$here/principles-part.sh" names)"

# milestone_issues: print each issue of the milestone with its criteria, "<issue> <criteria>", tab-separated. The
# criteria are the checklist lines in the issue's "## Acceptance criteria" sections. On a failed call, it returns 2.
milestone_issues() {
  get "$R/issues?milestone=$M&state=all&per_page=100" "$(section_def)"'def criteria:
    [section("acceptance criteria")[] | select(test("^[ \t]*([-*+]|[0-9]+[.)])[ \t]+\\[[ xX]\\]([ \t]|$)"))] | length;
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
pulls="$(pull_heads)" || exit 2
cites="$(pull_citations)" || exit 2
tags="$(git ls-remote --tags origin 'refs/tags/acceptance/*')" \
  || { echo "counts.sh: git ls-remote --tags origin failed" >&2; exit 2; }
escapes="$(bash "$here/escapes-part.sh")" || exit 2

# pr_comment_facts <issue>: print the facts that the comments of the PRs of the issue's branch give: "fail", "cause" and
# "citation" lines, as issue_facts lists them. On a failed call, it returns 2.
pr_comment_facts() {
  local n="$1" pr
  for pr in $(issue_prs "$n" <<<"$pulls"); do
    get "$R/issues/$pr/comments?per_page=100" "$(cited)$(fail_verdict_def)"'.[]
      | ((.body // "") | split("\n") | map(sub("\r$"; ""))) as $l
      | ([$l[] | select(is_fail_verdict)] | length) as $f
      | (.html_url // "#'"$pr"'") as $u
      | (select($f > 0)
         | "fail\t'"$n"'\t\($f)",
           ($l[] | select(startswith("factory-cause:")) | sub("^factory-cause:"; "") | gsub("^[ \t]+|[ \t]+$"; "")
            | . as $c | (if ("'"$CAUSES"'" | split(" ") | index([$c])) then . else "other" end)
            | "cause\t'"$n"'\t\(.)\t\($u)")),
        (.body | cited | "citation\t'"$n"'\t\(.)")' || return 2
  done
}

# issue_facts <issue>: print the issue's facts, one a line, tab-separated: "usage-comment <issue>" for each comment that
# starts with "factory-usage:", and "usage <issue> <line>" for each of its lines, with its tabs as spaces; "fail <issue>
# <fail verdict lines>" for each comment with a fail verdict on a PR of the issue's branch, "cause <issue> <cause>
# <verdict comment's URL>" for each factory-cause line in one, "citation <issue> <name>" for each citation in the body
# or a comment of a PR of the branch, then the facts that "escalations-part.sh facts" prints, and "amendments <issue>
# <amendments>". It reads pulls, cites, names and tags. On a failed call, it returns 2.
# Of the issue's comments, it gives escalations-part.sh each escalation as an "escalation-comment <comment's URL>
# <quote>" line, and each decision as a "decision-comment <comment's URL> <quote>" line, then a "decision-text <c or ->
# <line>" line for each of its lines, with its tabs as spaces: c marks a "factory-considered:" line. A comment's quote
# is the rest of its first line after its mark, or the first line after it that isn't blank when the rest is blank. The
# quote has its tabs as spaces, and no CR or spaces at its ends.
issue_facts() {
  local n="$1" out
  pr_comment_facts "$n" || return 2
  awk -F '\t' -v b="issue-$n-" -v n="$n" 'index($1, b) == 1 && $2 != "" {printf "citation\t%s\t%s\n", n, $2}' <<<"$cites"
  out="$(get "$R/issues/$n/comments?per_page=100" "$(comment_kind_def)"'def quote($mark): split("\n") | map(sub("\r$"; "") | gsub("\t"; " "))
      | ([(.[0] | ltrimstr($mark)), .[1:][]] | map(gsub("^ +| +$"; "")))
      | if .[0] != "" then .[0] else ([.[1:][] | select(. != "")] | first // "") end;
    .[] | (.body // "") as $b | (.html_url // "") as $u
    | if ($b | is_escalation) then "escalation-comment\t\($u)\t\($b | quote("factory-escalation:"))"
      elif ($b | is_decision) then
        "decision-comment\t\($u)\t\($b | quote("factory-decision:"))",
        ($b | sub("[\r\n]+$"; "") | split("\n")[] | sub("\r$"; "") | gsub("\t"; " ")
         | "decision-text\t\(if startswith("factory-considered:") then "c" else "-" end)\t\(.)")
      elif ($b | startswith("factory-usage:")) then
        "usage-comment",
        ($b | split("\n") | map(sub("\r$"; "") | gsub("\t"; " ")) | .[0] |= ltrimstr("factory-usage:")
         | .[] | select(test("[^ ]")) | "usage\t\(.)")
      else empty end')" || return 2
  NAMES="$names" bash "$here/escalations-part.sh" facts "$n" <<<"$out"
  awk -F '\t' -v n="$n" '$1 == "usage-comment" {print $1 "\t" n} $1 == "usage" {print $1 "\t" n "\t" $2}' <<<"$out"
  awk -v n="$n" '$2 ~ "^refs/tags/acceptance/" n "\\.[0-9]+$" {s++} END {printf "amendments\t%s\t%d\n", n, s}' <<<"$tags"
}

# shared_causes: from the facts on stdin, print one line for each cause of $SHARED_CAUSES that two or more
# issues share: "<cause> <issues>", tab-separated, with the issues as "#12, #13".
shared_causes() {
  awk -F '\t' -v shared="$SHARED_CAUSES" '$1 == "cause" && !seen[$3 FS $2]++ {
      k[$3]++; list[$3] = list[$3] (k[$3] > 1 ? ", " : "") "#" $2 }
    END { n = split(shared, c, " "); for (i = 1; i <= n; i++) if (k[c[i]] > 1) print c[i] "\t" list[c[i]] }'
}

# history_facts: print "history <milestone> <cause> <verdict comment's URL>", tab-separated, for each fail verdict cause of
# the last 3 milestones, the current one and the 2 before it, from milestone 1 on, in order of milestone number. The
# current milestone's come from $facts. On a failed call, it returns 2.
history_facts() {
  local m n out first=$((M > 2 ? M - 2 : 1))
  m=$first
  while [ "$m" -lt "$M" ]; do
    out="$(get "$R/issues?milestone=$m&state=all&per_page=100" '.[] | select(.pull_request | not) | .number')" || return 2
    for n in $out; do
      pr_comment_facts "$n" | awk -F '\t' -v m="$m" '$1 == "cause" { print "history\t" m "\t" $3 "\t" $4 }'
      [ "${PIPESTATUS[0]}" = 0 ] || return 2
    done
    m=$((m + 1))
  done
  awk -F '\t' -v m="$M" '$1 == "cause" { print "history\t" m "\t" $3 "\t" $4 }' <<<"$facts"
}

facts=""
numbers=""
while IFS="$(printf '\t')" read -r n k; do
  [ -n "$n" ] || continue
  numbers="$numbers$n "
  out="$(issue_facts "$n" < /dev/null)" || exit 2
  facts="${facts}criteria	$n	$k
$out
"
done <<<"$issues"
repeated="$(shared_causes <<<"$facts")"
history="$(history_facts)" || exit 2
filed=""
if [ -n "$file" ]; then filed="$(bash "$here/file-counts.sh" "$M" "$repeated" <<<"$facts")" || exit 2; fi
decisions_queue="$(awk -F '\t' '$1 == "decisions" {print $2}' <<<"$filed")"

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
    if (lines != "") printf "\n%s", lines }' <<<"$history"
bash "$here/escalations-part.sh" list <<<"$facts"
NAMES="$names" bash "$here/principles-part.sh" table <<<"$facts"
bash "$here/escalations-part.sh" uncovered "$decisions_queue" <<<"$facts"
bash "$here/narrowed-part.sh" "$numbers" || exit 2
printf '%s\n' "$escapes"
bash "$here/usage-part.sh" "$numbers" <<<"$facts"
