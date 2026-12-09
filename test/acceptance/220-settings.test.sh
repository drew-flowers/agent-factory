#!/usr/bin/env bash
# #220: Given a milestone, then "product lines" leaves out the ACCEPTANCE_DIR and IGNORE_SIZE that .factory/config
# sets, not the template's. ACCEPTANCE_DIR is a folder: a path in a folder whose name only starts with it counts. A
# trailing slash on it names the same folder.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"

fx_set main ACCEPTANCE_DIR spec/
fx_set main IGNORE_SIZE "'\.md\$'"
g switch -q -C main origin/main

m_issue 12 8
m_pr 30 issue-12-a closed
m_merged 30
m_file 30 spec/a.test.sh 10 0
m_file 30 spec/deep/b.sh 6 6
m_file 30 spec2/b.sh 1 0
m_file 30 test/acceptance/c.test.sh 4 0
m_file 30 README.md 5 0
m_file 30 docs/guide.md 2 2
m_file 30 x.lock 2 0
#   spec2/b.sh 1, test/acceptance/c.test.sh 4, x.lock 2.

run_counts 8
expect_status 0
expect_cell '#12' '^product lines$' 7
exit 0
