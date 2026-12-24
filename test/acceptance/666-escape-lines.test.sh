#!/usr/bin/env bash
# #666: For every line in the body of a type:bug issue that isn't a counted line, counts.sh counts nothing for it and
# exits 0. A counted line is an escape line in the section "## Escape", outside a code block. Each line that must not
# count has a PR number of its own, which names it when it counts. Two states: the body has a counted line, or none.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/666-lib.sh"
m_issue 60 8

short="${SHA%?}"
body="## Goal
$(e_line 101 pass no 1)

## Escape
 $(e_line 102 pass no 1)
- $(e_line 103 pass no 1)
factory-escape: #104 $SHA verdict=fail noted=no breaks=#1
factory-escape: #105 $SHA verdict=pass breaks=#1
factory-escape: #106 $SHA noted=no verdict=pass breaks=#1
$(e_line 107 pass no 1) today
factory-escape: #108 $short verdict=pass noted=no breaks=#1
factory-escape: #109 ${SHA}0 verdict=pass noted=no breaks=#1
\`\`\`
$(e_line 110 pass no 1)
\`\`\`
~~~
$(e_line 111 pass no 1)
~~~
\`\`\`\`markdown
\`\`\`
$(e_line 112 pass no 1)
\`\`\`
\`\`\`\`
\`\`\`
\`\`\`text
$(e_line 113 pass no 1)
\`\`\`

## Notes
$(e_line 114 pass no 1)"
NONE='Verifier escapes: 0 (pass: 0, 0 not noted. human: 0, 0 not noted)'

# No counted line.
e_issue 9 null open "$body" type:bug
grep -qF "#112 $SHA" <<<"$(jq -r '.issues["9"].body' "$FAKE_GH_STATE")" || fail "the scene lacks its lines"
run_counts 8
expect_status 0
expect_escapes "$NONE"

# The body also has a counted line, with white space and a CR after it, below a line of code that opens no block.
counted="$(e_line 200 human yes 2)"$' \t\r'
e_issue 9 null open "$body"$'\n\n## Escape\n```x``` is code in a line.\n'"$counted" type:bug
run_counts 8
expect_status 0
expect_escapes 'Verifier escapes: 1 (pass: 0, 0 not noted. human: 1, 0 not noted)' \
  "- #9: PR #200, verdict human, noted, breaks #2 ($(e_url 9))"
exit 0
