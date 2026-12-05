#!/usr/bin/env bash
# #121: Given a new head that differs from the old head in the indent of one line that the PR changed, when the
# gate runs, then it exits 1 with "- no verdict for <new head>: run verify-pr".
# The line is "return True" in app.py, which the PR added with 8 spaces. With 4 spaces it leaves the "if", so
# every user is allowed.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/121-lib.sh"

for indent in '    ' '            ' $'\t'; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    old_head
    app_py "$indent" > "$WORK/app.py"
    fx_commit_here "Change an indent"
    new_head -w
    expect_no_verdict
  ) || { echo "case: the indent of 'return True' is now '$indent'" >&2; exit 1; }
done

# The same change in the commit of the old head itself, not in a commit on top of it.
( source "$(dirname "$0")/../lib/factory.sh"
  old_head
  app_py '    ' > "$WORK/app.py"
  g add -A
  g commit -q --amend -m "Implement #5"
  new_head -w
  expect_no_verdict
) || { echo "case: the old head's commit, amended with another indent" >&2; exit 1; }

# The same change after a rebase onto a base that moved in other files.
( source "$(dirname "$0")/../lib/factory.sh"
  old_head
  moved_base
  app_py '    ' > "$WORK/app.py"
  fx_commit_here "Change an indent"
  new_head
  expect_no_verdict
) || { echo "case: a rebase, then another indent" >&2; exit 1; }
exit 0
