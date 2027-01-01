# shellcheck shell=bash
# The gate's reading of the body of issue $n. merge-gate.sh sources it, after issue-section.sh. Runs on macOS's bash 3.2.
# Its first command names the variables that it shares with merge-gate.sh, which shellcheck can't follow.

: "${n-}"

# issue_section <heading>: the lines of the "## <heading>" section of the body of issue $n. The section also ends at a
# thematic break, such as the "---" over the footer of each issue that the factory files. Exits 1 when it can't read
# the body.
issue_section() {
  gh api "$R/issues/$n" --jq "$(section_def)"'.body | section("'"$1"'"; {breaks: true}) | .[]' \
    || { echo "can't read the body of issue #$n" >&2; exit 1; }
}

# risk_lines: the reasons in the lines of a "## Risk" section on stdin, one a line: its non-empty lines. Each
# line loses white space at either end, and then one list mark, "- ", "* " or "+ ", at its start.
risk_lines() {
  LC_ALL=C awk '{ gsub(/^[[:space:]]+|[[:space:]]+$/, ""); sub(/^[-*+]([ \t]|$)/, "")
    sub(/^[[:space:]]+/, ""); if ($0 != "") print }'
}

# named_tests: the named tests in the lines of a "## Locked tests" section on stdin, one a line: each path in
# backticks, without the white space at either end.
named_tests() {
  LC_ALL=C awk '{
    while (match($0, /`+[^`]+`+/)) {
      path = substr($0, RSTART, RLENGTH); $0 = substr($0, RSTART + RLENGTH)
      gsub(/^`+[[:space:]]*|[[:space:]]*`+$/, "", path); print path
    } }'
}
