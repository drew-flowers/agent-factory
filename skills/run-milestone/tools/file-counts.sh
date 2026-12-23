#!/usr/bin/env bash
# file-counts.sh <milestone> <shared causes>: file the queue issues of counts.sh --file, from the facts on standard
# input, as counts.sh collects them. <shared causes> is a line "<cause>\t<issues>" for each cause other than code or
# other that two or more issues share, or nothing. Each such cause gets a queue issue, labelled
# factory:needs-refinement, whose title names the cause and the milestone and whose body links each fail verdict
# comment with that cause. The body's line "factory-source: run" gives the issue's source, as queue.sh reads it. A
# cause that already has one, open or closed, from an earlier run, gets no second: the body's last line,
# "factory-counts: <cause> milestone <M>", marks it.
# The decisions that no principle covers, the "Q" and "L" facts, get one queue issue, with the same label, whose title
# names the milestone and whose body quotes each decision with its URL and the quote of the escalation that it
# answers. It says that a principle or a rule needs two decisions of one kind, and a fix for tooling needs one. Its
# body has the line "factory-source: run". A milestone that already has one, open or closed, gets no second: the
# body's last line, "factory-counts: decisions milestone <M>", marks it.
# It prints "<cause>\t#<number>" for each cause's new issue, then "decisions\t#<number>" for the decisions' one. Its
# messages name counts.sh, the script that the reader ran.
#   exit 0  done
#   exit 2  a call to GitHub failed; it names the call
# Runs on macOS's bash 3.2.
set -u
M="$1"
repeated="$2"
facts="$(cat)"
R="repos/{owner}/{repo}"
source "$(dirname "${BASH_SOURCE[0]}")/github-read.sh"
SELF=counts.sh

# file_queue_issue <title> <body>: create a queue issue, and print its number. On a failed call, it names the call
# and returns 2.
file_queue_issue() {
  local path="$R/issues"
  gh api "$path" -f title="$1" -f body="$2" -f 'labels[]=factory:needs-refinement' --jq .number \
    || { echo "$SELF: GitHub call failed: POST $path" >&2; return 2; }
}

uncovered=""
if grep -q '^Q' <<<"$facts"; then uncovered=1; fi
[ -n "$repeated$uncovered" ] || exit 0
known="$(get "$R/issues?state=all&per_page=100" '.[] | (.body // "") | split("\n")[] | sub("\r$"; "")
  | select(startswith("factory-counts: "))')" || exit 2
if [ -n "$repeated" ]; then
  while IFS="$(printf '\t')" read -r cause list; do
    mark="factory-counts: $cause milestone $M"
    if grep -qxF -- "$mark" <<<"$known"; then continue; fi
    links="$(awk -F '\t' -v c="$cause" '$1 == "C" && $3 == c && !seen[$4]++ {print "- #" $2 ": " $4}' <<<"$facts")"
    body="Fail verdicts in milestone $M named the cause \`$cause\` in $list. A cause that comes up again can become a rule.

$links

factory-source: run
$mark"
    num="$(file_queue_issue "The cause $cause came up in more than one issue of milestone $M" "$body")" || exit 2
    printf '%s\t#%s\n' "$cause" "$num"
  done <<<"$repeated"
fi
mark="factory-counts: decisions milestone $M"
if [ -n "$uncovered" ] && ! grep -qxF -- "$mark" <<<"$known"; then
  quotes="$(awk -F '\t' '$1 == "Q" { if (q++) print ""; print "- #" $2 ": " $4 ", " $6; print "" }
    $1 == "L" { l = substr($0, length($1 FS $2 FS $3 FS) + 1); print (l == "" ? "  >" : "  > " l) }' <<<"$facts")"
  body="These decisions of the owner in milestone $M name no principle. Each quote gives the first line of the \
escalation that its decision answers. Decisions of one kind can become a principle, a rule or a fix for tooling. A \
principle or a rule needs two decisions of one kind, and a fix for tooling needs one.

$quotes

factory-source: run
$mark"
  num="$(file_queue_issue "Decisions that no principle covers in milestone $M" "$body")" || exit 2
  printf 'decisions\t#%s\n' "$num"
fi
