#!/usr/bin/env bash
# #121: Given a new head that differs from the old head only by one added blank line, when the gate runs, then it
# exits 1 with "- no verdict for <new head>: run verify-pr".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/121-lib.sh"

# The blank line is among the lines that the PR added to app.py, at the end or the start of a file that the PR
# added, or at the end of a file that the PR doesn't change.
for where in added-lines end-of-added-file start-of-added-file other-file; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    old_head
    case "$where" in
      added-lines) app_py '        ' $'\n' > "$WORK/app.py" ;;
      end-of-added-file) printf 'one\ntwo\n\n' > "$WORK/notes.txt" ;;
      start-of-added-file) printf '\none\ntwo\n' > "$WORK/notes.txt" ;;
      other-file) printf 'a product\n\n' > "$WORK/README.md" ;;
    esac
    fx_commit_here "Add a blank line"
    new_head --ignore-blank-lines
    expect_no_verdict
  ) || { echo "case: a blank line, $where" >&2; exit 1; }
done
exit 0
