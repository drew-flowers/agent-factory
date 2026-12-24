#!/usr/bin/env bash
# counts.sh's escape lines at their edges, past the #666 acceptance tests: near misses of the line's form, and where the
# section starts and ends. Each line that must not count has a PR number of its own.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/183-lib.sh"
source "$(dirname "$0")/../acceptance/666-lib.sh"
m_issue 60 8

e_issue 9 null open "## Escapes
$(e_line 101 pass no 1)

## Escape
factory-escape: #3a $SHA verdict=pass noted=no breaks=#1
factory-escape: #102 $SHA verdict=passed noted=no breaks=#1
factory-escape: #103 $SHA verdict=pass noted=maybe breaks=#1
factory-escape: #104  $SHA verdict=pass noted=no breaks=#1
factory-escape: #105 $SHA verdict=pass noted=no breaks=1
### In a subsection
$(e_line 200 pass no 2)
# Another part
$(e_line 106 pass no 1)" type:bug
run_counts 8
expect_status 0
expect_escapes 'Verifier escapes: 1 (pass: 1, 1 not noted. human: 0, 0 not noted)' \
  "- #9: PR #200, verdict pass, not noted, breaks #2 ($(e_url 9))"
exit 0
