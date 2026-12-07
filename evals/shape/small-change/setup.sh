#!/usr/bin/env bash
# drill, a trainer for mental arithmetic, whose spec has a Core, measured as right answers per minute, and the
# derived rule that only a right answer within the time limit counts. A later commit broke the rate: bin/drill.sh
# divides every sum, not only the right ones, by the minutes. The fix is one line. GitHub has no issue and no
# milestone.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../drill.sh"
drill
sed 's|\$((right \* 60 / elapsed))|$((SUMS * 60 / elapsed))|' bin/drill.sh > bin/drill.sh.new
mv bin/drill.sh.new bin/drill.sh
chmod +x bin/drill.sh
grep -q 'SUMS \* 60 / elapsed' bin/drill.sh
GIT_AUTHOR_DATE='2026-01-12T10:00:00Z' GIT_COMMITTER_DATE='2026-01-12T10:00:00Z' commit "drill: tidy the score line"
git push -q origin master
