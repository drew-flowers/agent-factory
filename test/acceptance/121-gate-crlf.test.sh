#!/usr/bin/env bash
# #121: Given a new head that differs from the old head only in line endings, LF to CRLF, in a file that the PR
# changed, when the gate runs, then it exits 1 with "- no verdict for <new head>: run verify-pr".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/121-lib.sh"

# The file is one that the PR added, or app.py, which main has too. In app.py, every line gets CRLF, or only the
# lines that the PR added. $'...' puts a real CR in the sed script, because BSD sed reads \r as r.
for file in added-file changed-file changed-lines; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    old_head
    case "$file" in
      added-file) printf 'one\r\ntwo\r\n' > "$WORK/notes.txt" ;;
      changed-file) app_py | sed $'s/$/\r/' > "$WORK/app.py" ;;
      changed-lines) app_py | sed $'2,4s/$/\r/' > "$WORK/app.py" ;;
    esac
    git -C "$WORK" diff | LC_ALL=C grep -q $'^+.*\r$' || fail "setup: no line ending changed to CRLF"
    fx_commit_here "Change line endings to CRLF"
    new_head -w
    expect_no_verdict
  ) || { echo "case: CRLF line endings, $file" >&2; exit 1; }
done
exit 0
