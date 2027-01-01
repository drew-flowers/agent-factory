#!/usr/bin/env bash
# issue-facts.sh <milestone>: print the facts of counts.sh's section, which its parts read, one a line, tab-separated.
# First, for each issue of the milestone, lowest number first, "criteria <issue> <criteria>", where the criteria are the
# checklist lines in the issue's "## Acceptance criteria" sections, then the issue's facts, as issue_facts lists them.
# Then "shared <cause> <issues>" for each cause of SHARED_CAUSES that two or more issues share, and "history <milestone>
# <cause> <verdict comment's URL>", as history_facts lists them. counts.sh sets NAMES, the principles' names, one a
# line, CAUSES, each cause, and SHARED_CAUSES.
#   exit 0  it printed the facts
#   exit 2  a call to GitHub, or git ls-remote of origin, failed; it names the call, and prints nothing
# Runs on macOS's bash 3.2.
set -u
M="$1"
R="repos/{owner}/{repo}"
here="$(dirname "${BASH_SOURCE[0]}")"
source "$here/github-read.sh"
source "$here/../../work-issue/tools/issue-locks.sh"
export SELF=counts.sh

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

# pull_citations: print "<name> <head ref>" for each citation in the body of a PR. On a failed call, it returns 2.
pull_citations() {
  get "$R/pulls?state=all&per_page=100" "$(cited)"'.[] | .head.ref as $r | .body | cited | "\(.) \($r)"'
}

# pr_comment_facts <issue>: print the facts that the comments of the PRs of the issue's branch give: "fail", "cause" and
# "citation" lines, as issue_facts lists them. On a failed call, it returns 2.
pr_comment_facts() {
  local n="$1" pr
  for pr in $(on_issue_branch "$n" <<<"$pulls"); do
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
# or a comment of a PR of the branch, then the facts that decided prints, and "amendments <issue> <amendments>". It reads
# pulls, cites and tags. On a failed call, it returns 2.
# Of the issue's comments, it gives decided each escalation as an "escalation-comment <comment's URL>
# <quote>" line, and each decision as a "decision-comment <comment's URL> <quote>" line, then a "decision-text <c or ->
# <line>" line for each of its lines, with its tabs as spaces: c marks a "factory-considered:" line. A comment's quote
# is the rest of its first line after its mark, or the first line after it that isn't blank when the rest is blank. The
# quote has its tabs as spaces, and no CR or spaces at its ends.
issue_facts() {
  local n="$1" out amendments=""
  pr_comment_facts "$n" || return 2
  on_issue_branch "$n" <<<"$cites" | awk -v n="$n" '{printf "citation\t%s\t%s\n", n, $1}'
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
  decided "$n" "$out"
  awk -F '\t' -v n="$n" '$1 == "usage-comment" {print $1 "\t" n} $1 == "usage" {print $1 "\t" n "\t" $2}' <<<"$out"
  read_issue_locks "$n" <<<"$(tag_names <<<"$tags")"
  printf 'amendments\t%s\t%d\n' "$n" "$(grep -c . <<<"$amendments")"
}

# decided <issue> <lines>: from the issue's comments, as issue_facts reads them, print the facts of its escalations
# and its decisions. The decision that answers an escalation is the newest decision after it and before the next
# escalation. The escalation that a decision answers is the newest escalation before it. First "escalations <issue>
# <escalations>". Then, for each escalation, "escalation <issue> <escalation's URL> <its quote> <decision's URL>
# <decision's quote>", with the last two empty when no decision answers it. A decision names a principle when a line of
# it, other than a "factory-considered:" line, holds the name of a principle, one of $NAMES, as a whole word: no letter,
# digit, "_" or "-" joins it at either end. For each decision that names none, "uncovered-decision <issue> <k>
# <comment's URL> <its quote> <what it answers>", which is "answers: " and the quote of the escalation that it answers,
# or "no escalation". Then "decision-line <issue> <k> <line>" for each of its lines, where k counts the issue's
# decisions from 1. Then "settled <issue> 1" if the issue has an escalation and a decision that names a principle.
decided() {
  awk -F '\t' -v n="$1" '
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
      printf "uncovered-decision\t%s\t%d\t%s\t%s\t%s\n", n, q, url, quote, (asked == "" ? "no escalation" : "answers: " asked)
      for (i = 1; i <= nl; i++) printf "decision-line\t%s\t%d\t%s\n", n, q, line[i]
    }
    $1 == "escalation-comment" { flush(); e++; xurl[e] = $2; xq[e] = $3; asked = $3; next }
    $1 == "decision-comment" { flush(); open = 1; q++; url = $2; quote = $3; named = 0; nl = 0; if (e) { aurl[e] = $2; aq[e] = $3 }
      next }
    $1 == "decision-text" { line[++nl] = substr($0, length($1 FS $2 FS) + 1); if ($2 != "c" && principled(line[nl])) named = 1 }
    END {
      flush()
      printf "escalations\t%s\t%d\n", n, e
      for (i = 1; i <= e; i++) printf "escalation\t%s\t%s\t%s\t%s\t%s\n", n, xurl[i], xq[i], aurl[i], aq[i]
      if (e && settled) printf "settled\t%s\t1\n", n
    }' <<<"$2"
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

issues="$(milestone_issues)" || exit 2
issues="$(printf '%s\n' "$issues" | grep -E $'^[0-9]+\t[0-9]+$' | sort -n -u)"
pulls="$(pull_heads)" || exit 2
cites="$(pull_citations)" || exit 2
tags="$(git ls-remote --tags origin 'refs/tags/acceptance/*')" \
  || { echo "counts.sh: git ls-remote --tags origin failed" >&2; exit 2; }
facts=""
while IFS="$(printf '\t')" read -r n k; do
  [ -n "$n" ] || continue
  out="$(issue_facts "$n" < /dev/null)" || exit 2
  facts="${facts}criteria	$n	$k
$out
"
done <<<"$issues"
repeated="$(shared_causes <<<"$facts")"
history="$(history_facts)" || exit 2
printf '%s' "$facts"
[ -z "$repeated" ] || awk '{ print "shared\t" $0 }' <<<"$repeated"
[ -z "$history" ] || printf '%s\n' "$history"
