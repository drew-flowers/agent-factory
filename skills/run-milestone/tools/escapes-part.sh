#!/usr/bin/env bash
# escapes-part.sh: print the part "Verifier escapes: <N>" of counts.sh's section, after a blank line. counts.sh's
# header says what the part holds.
#   exit 0  it printed the part
#   exit 2  a call to GitHub failed; it names the call, and prints nothing
# Runs on macOS's bash 3.2.
set -u
here="$(dirname "${BASH_SOURCE[0]}")"
source "$here/github-read.sh"
export SELF=counts.sh
R="repos/{owner}/{repo}"

# escape_lines: print "<bug>\t<line number>\t<PR>\t<verdict>\t<noted>\t<broken issue>\t<URL>" for each escape line of
# the type:bug issues, as the section reads them, in the order that it lists them. On a failed call, it returns 2.
escape_lines() {
  local lines
  lines="$(get "$R/issues?labels=type:bug&state=all&per_page=100" "$(section_def)"'.[] | select(.pull_request | not)
    | .number as $n | (.html_url // "#\($n)") as $u | .body | section("escape") | to_entries[] | .key as $k | .value
    | capture("^factory-escape: #(?<pr>[0-9]+) [0-9a-f]{40} verdict=(?<v>pass|human) noted=(?<noted>yes|no) breaks=#(?<b>[0-9]+)\\s*$")
    | "\($n)\t\($k)\t\(.pr)\t\(.v)\t\(.noted)\t\(.b)\t\($u)"')" || return 2
  awk 'NF' <<<"$lines" | LC_ALL=C sort -t "$(printf '\t')" -k1,1n -k2,2n
}

escapes="$(escape_lines)" || exit 2
echo
awk -F '\t' 'NF { n[$4]++; if ($5 == "no") missed[$4]++ }
  END { printf "Verifier escapes: %d (pass: %d, %d not noted. human: %d, %d not noted)\n",
    n["pass"] + n["human"], n["pass"], missed["pass"], n["human"], missed["human"] }' <<<"$escapes"
if [ -n "$escapes" ]; then
  echo
  awk -F '\t' '{ print "- #" $1 ": PR #" $3 ", verdict " $4 ", " ($5 == "no" ? "not noted" : "noted") ", breaks #" $6 " (" $7 ")" }' \
    <<<"$escapes"
fi
