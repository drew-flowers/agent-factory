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
# Each part comes from a script beside counts.sh: causes-part.sh prints the table and the shared causes, then come
# escalations-part.sh, principles-part.sh, narrowed-part.sh, escapes-part.sh and usage-part.sh. issue-facts.sh collects
# the facts that the parts read, and principle-names.sh prints the principles' names.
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
here="$(dirname "${BASH_SOURCE[0]}")"
source "$here/github-read.sh"
[ $# = 1 ] && whole_number "$M" above-0 no-leading-zeros >/dev/null || { echo "usage: counts.sh [--file] <milestone number>" >&2; exit 1; }
export CAUSES="criterion test check code copy tooling other"
export SHARED_CAUSES="criterion test check tooling"
NAMES="$(bash "$here/principle-names.sh")"
export NAMES

facts="$(bash "$here/issue-facts.sh" "$M")" || exit 2
escapes="$(bash "$here/escapes-part.sh")" || exit 2
numbers="$(awk -F '\t' '$1 == "criteria" {printf "%s ", $2}' <<<"$facts")"
filed=""
if [ -n "$file" ]; then
  repeated="$(awk -F '\t' '$1 == "shared" {print $2 "\t" $3}' <<<"$facts")"
  filed="$(bash "$here/file-counts.sh" "$M" "$repeated" <<<"$facts")" || exit 2
fi
decisions_queue="$(awk -F '\t' '$1 == "decisions" {print $2}' <<<"$filed")"

bash "$here/causes-part.sh" "$numbers" "$filed" <<<"$facts"
bash "$here/escalations-part.sh" list <<<"$facts"
bash "$here/principles-part.sh" <<<"$facts"
bash "$here/escalations-part.sh" uncovered "$decisions_queue" <<<"$facts"
bash "$here/narrowed-part.sh" "$numbers" || exit 2
printf '%s\n' "$escapes"
bash "$here/usage-part.sh" "$numbers" <<<"$facts"
