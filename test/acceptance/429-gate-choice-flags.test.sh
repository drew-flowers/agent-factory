#!/usr/bin/env bash
# #429: Given a PR into milestone-2 whose body has lines that start with "factory-choice:", the gate merges the PR,
# and its flags for the milestone review include each such line once, in the order of the body. The flag is the
# whole line, with each ";" replaced by ",", and with no CR at its end. The factory-flags: comment on the PR, split
# at each "; ", gives back one flag for each line. The cases:
# - one: one line, among other lines of the body. The gate runs for real, and the comment quotes the line once.
# - three: three lines, apart from each other, among other lines of the body.
# - crlf: the body of "three" with CRLF at the end of each line, as GitHub's web page writes a body.
# - semicolons: a line that holds "a; b", and a line with ";" in other places: with no space after it, two in a row
#   and at the end. The comment, split at each "; ", gives one flag for each line, and the first holds "a, b".
# - text: lines with characters that a shell, printf or a regex would read, a tab inside the line, spaces at its end,
#   a line that is only the prefix, and a last line with no newline after it. Each flag is its whole line.
source "$(dirname "$0")/429-lib.sh"
ch_fixture

ch_pr milestone-2 "$(ch_body $'Closes #5\n\nfactory-choice: step 4: took option B: best on the three tests\n\nA note.\n')"
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into milestone-2"
state_is '.pulls["9"].merged == true'
ch_expect one ch_choice_flags "factory-choice: step 4: took option B: best on the three tests"
ch_expect one-comment ch_comment_flags "factory-choice: step 4: took option B: best on the three tests"

three=$'Closes #5\n\nfactory-choice: first: one\nA line between.\nfactory-choice: second: two\n\n## Notes\n'
three+=$'- a note\nfactory-choice: third: three\n'
ch_pr milestone-2 "$(ch_body "$three")"
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into milestone-2"
ch_expect three ch_choice_flags "factory-choice: first: one" "factory-choice: second: two" "factory-choice: third: three"
ch_expect three-comment ch_comment_flags \
  "factory-choice: first: one" "factory-choice: second: two" "factory-choice: third: three"

ch_pr milestone-2 "$(ch_body "${three//$'\n'/$'\r\n'}")"
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into milestone-2"
ch_expect crlf ch_choice_flags "factory-choice: first: one" "factory-choice: second: two" "factory-choice: third: three"
ch_expect crlf-comment ch_comment_flags \
  "factory-choice: first: one" "factory-choice: second: two" "factory-choice: third: three"
! grep -q $'\r' "$OUT" || fail "case crlf: the gate's output holds a CR"
! jq -r '.comments["9"][].body' "$FAKE_GH_STATE" | grep -q $'\r' || fail "case crlf: the factory-flags: comment holds a CR"

ch_pr milestone-2 "$(ch_body $'Closes #5\nfactory-choice: a; b\nfactory-choice: x;y;; z;\n')"
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into milestone-2"
ch_expect semicolons ch_choice_flags "factory-choice: a, b" "factory-choice: x,y,, z,"
ch_expect semicolons-comment ch_comment_flags "factory-choice: a, b" "factory-choice: x,y,, z,"

text=$'Closes #5\nfactory-choice: $HOME `id` %s %n \\ "q" \'s\' * [x] .* ^$\nfactory-choice:\n'
text+=$'factory-choice: a\ttab inside\nfactory-choice: spaces at the end  \nfactory-choice: no newline'
ch_pr milestone-2 "$(ch_body "$text")"
fx_gate 9 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into milestone-2"
ch_expect text ch_choice_flags "factory-choice: \$HOME \`id\` %s %n \\ \"q\" 's' * [x] .* ^\$" "factory-choice:" \
  $'factory-choice: a\ttab inside' "factory-choice: spaces at the end  " "factory-choice: no newline"
exit 0
