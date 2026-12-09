#!/usr/bin/env bash
# counts.sh's criteria at their edges, past the #220 acceptance tests: the forms of a checklist line, fenced code
# and subsections, and a failed call for a PR's files.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/183-lib.sh"
source "$(dirname "$0")/../acceptance/220-lib.sh"

m_issue 12 8
m_body 12 '## Acceptance Criteria
- [ ] one
* [x] two
+ [X] three
1. [ ] four
2) [ ] five
  - [ ] six, nested
-[ ] not one: no space
- [] not one: no box
- [y] not one
```
- [ ] not one: in a fence
```
~~~
## Not a heading: in a fence
- [ ] not one either
~~~
### A subsection
- [ ] seven
# Another part
- [ ] not one'
m_pr 30 issue-12-a closed
m_merged 30
m_file 30 src/a.sh 3 1
m_file 30 notes.md 2 0
m_file 30 test/acceptance/x.test.sh 5 0
fx_state '.pulls["30"].files += [{filename: "src/null.sh", status: "modified", additions: null, deletions: null}]'

run_counts 8
expect_status 0
expect_cell '#12' '^criteria$' 7

# A failed call for a PR's files: exit 2, naming the call, and no section.
FAKE_GH_FAIL='^GET .*/pulls/30/files' run_counts 8
expect_status 2
grep -q '^counts.sh: GitHub call failed: GET .*/pulls/30/files' "$OUT.err" || fail "no message names the call: $(cat "$OUT.err")"
[ ! -s "$OUT" ] || fail "printed a section after a failed call"

exit 0
