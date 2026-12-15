#!/usr/bin/env bash
# #388: The lines of an issue's "## Risk" section are its non-empty lines, up to the next heading of level 1 or 2.
# From each line, the gate removes a list mark ("- ", "* " or "+ ") at the start, white space at either end, and a CR
# at the end. The gate gives one flag "issue #5 is risk:high: <line>" for each line, in order. Each case is a PR into
# milestone-2 for a risk:high issue, with one of these bodies:
# - marks: each list mark; a line with no mark; spaces and tabs at either end; a CR at the end; a line with two
#   marks, of which only the first goes; a dash with no space after it, which isn't a mark; a heading of level 3,
#   which doesn't end the section; characters that a shell or printf would read; empty lines. A heading of level 1
#   ends the section, so the line after it isn't a reason.
# - crlf: a body whose every line ends in CRLF, as a body edited on GitHub's web page has, with sections before and
#   after the "## Risk" section.
# - last: the "## Risk" section is the last of the body, after a section with list lines of its own, and its last
#   line has no newline.
source "$(dirname "$0")/388-lib.sh"
rr_fixture

# lines_case <case> <body> <line>...: the gate's flags for the issue with <body> are these lines, in this order.
lines_case() {
  local name="$1" body="$2" l flags=()
  shift 2
  for l in "$@"; do flags+=("issue #5 is risk:high: $l"); done
  rr_pr milestone-2 "$body"
  fx_gate 9 --dry-run
  rr_expect_flags "$name" "${flags[@]}"
  rr_expect_no_low
}

marks=$'## Goal\nA goal.\n\n## Risk\n- dash item\n* star item\n+ plus item\nplain line\n'
marks+=$'\t tabs and spaces \t\n   spaces only at the ends   \n- CR item\r\n\n- - only the first mark\n'
marks+=$'-no space after the dash\n### A level 3 heading\n**bold** `code` $HOME \\ %s "quoted" \'single\'\n'
marks+=$'\n# A level 1 heading\n- not a reason\n'
lines_case marks "$marks" "dash item" "star item" "plus item" "plain line" "tabs and spaces" \
  "spaces only at the ends" "CR item" "- only the first mark" "-no space after the dash" "### A level 3 heading" \
  "**bold** \`code\` \$HOME \\ %s \"quoted\" 'single'"

crlf=$'## Goal\r\nA goal.\r\n\r\n## Risk\r\n- one\r\n- two\r\n\r\n## Docs\r\n- `docs/specs/x.md`\r\n'
lines_case crlf "$crlf" "one" "two"

last=$'## Goal\nA goal.\n\n## Out of scope\n- not a reason\n\n## Risk\n- first\n- last, with no newline'
lines_case last "$last" "first" "last, with no newline"
exit 0
