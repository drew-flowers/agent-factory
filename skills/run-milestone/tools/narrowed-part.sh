#!/usr/bin/env bash
# narrowed-part.sh <issue numbers>: print the part "Narrowed criteria: <N>" of counts.sh's section, after a blank line.
# <issue numbers> is the milestone's, with a space after each. counts.sh's header says what the part holds.
#   exit 0  it printed the part
#   exit 2  a call to GitHub failed; it names the call
# Runs on macOS's bash 3.2.
set -u
here="$(dirname "${BASH_SOURCE[0]}")"
source "$here/github-read.sh"
export SELF=counts.sh
R="repos/{owner}/{repo}"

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

narrowed="$(narrowed_lines "$1")" || exit 2
echo
echo "Narrowed criteria: $(grep -c . <<<"$narrowed")"
if [ -n "$narrowed" ]; then
  echo
  awk -F '\t' '{ print "- #" $1 ": " $4 " (" $5 ")" }' <<<"$narrowed"
fi
