#!/usr/bin/env bash
# #121: Given a new head that differs from the old head only by a space at the end of a line, when the gate runs,
# then it exits 1 with "- no verdict for <new head>: run verify-pr".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/121-lib.sh"

# The line is one that the PR added to app.py, one in a file that the PR added, one in app.py that the PR left
# alone, or one in a file that the PR doesn't change.
for line in added-line added-file other-line other-file; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    old_head
    case "$line" in
      added-line) app_py '        ' ' ' > "$WORK/app.py" ;;
      added-file) printf 'one\ntwo \n' > "$WORK/notes.txt" ;;
      other-line) { echo 'def allowed(user): '; app_py | tail -n +2; } > "$WORK/app.py" ;;
      other-file) echo "a product " > "$WORK/README.md" ;;
    esac
    fx_commit_here "Add a space at the end of a line"
    new_head -w
    expect_no_verdict
  ) || { echo "case: a space at the end of a line, $line" >&2; exit 1; }
done
exit 0
