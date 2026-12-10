#!/usr/bin/env bash
# #121, #131: Given a new head that differs from the head with the pass verdict only in white space, when the gate
# runs, then it doesn't carry the verdict over: it exits 1 with "- no verdict for <new head>: run verify-pr", and
# the PR doesn't merge (ADR 0020).
# #121's old head adds 3 lines to app.py, which main has too, and adds notes.txt (121-lib.sh). The kinds of white
# space:
# - One added blank line: among the lines that the PR added to app.py, at the end or the start of a file that the
#   PR added, or at the end of a file that the PR doesn't change.
# - Line endings, LF to CRLF, in a file that the PR changed: one that the PR added, or app.py. In app.py, every line
#   gets CRLF, or only the lines that the PR added. $'...' puts a real CR in the sed script, because BSD sed reads
#   \r as r.
# - The indent of "return True" in app.py, which the PR added with 8 spaces. With 4 spaces it leaves the "if", so
#   every user is allowed. Also the same change in the commit of the old head itself, and the same change after a
#   rebase onto a base that moved in other files.
# - A space at the end of a line: one that the PR added to app.py, one in a file that the PR added, one in app.py
#   that the PR left alone, or one in a file that the PR doesn't change.
# #131's H1 adds "    admin = yes" after line 3 of users.conf (131-lib.sh). H2 is H1 with one change of white
# space: in the line that the PR added, in a line next to it, in a line of the changed file far from it, as a blank
# line, or in a line ending.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/121-lib.sh"
source "$(dirname "$0")/29-lib.sh"

old_head
keep old OLD_HEAD HEAD_SHA BRANCH

for where in added-lines end-of-added-file start-of-added-file other-file; do
  ( use old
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

for file in added-file changed-file changed-lines; do
  ( use old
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

for indent in '    ' '            ' $'\t'; do
  ( use old
    app_py "$indent" > "$WORK/app.py"
    fx_commit_here "Change an indent"
    new_head -w
    expect_no_verdict
  ) || { echo "case: the indent of 'return True' is now '$indent'" >&2; exit 1; }
done

( use old
  app_py '    ' > "$WORK/app.py"
  g add -A
  g commit -q --amend -m "Implement #5"
  new_head -w
  expect_no_verdict
) || { echo "case: the old head's commit, amended with another indent" >&2; exit 1; }

( use old
  moved_base
  app_py '    ' > "$WORK/app.py"
  fx_commit_here "Change an indent"
  new_head
  expect_no_verdict
) || { echo "case: a rebase, then another indent" >&2; exit 1; }

for line in added-line added-file other-line other-file; do
  ( use old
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

# 131-lib.sh has a moved_base of its own, so #131's cases run in a subshell.
( source "$(dirname "$0")/131-lib.sh"
  fresh
  fx_repo main on
  stanzas 6 > "$WORK/users.conf"
  h1 users.conf 3 '    admin = yes'
  keep h1 OLD_HEAD LOCKED HEAD_SHA BRANCH
  for ws in trailing-space tab no-indent next-line far-line blank-line crlf; do
    ( use h1
      f="$WORK/users.conf"
      # awk, not sed: BSD sed has no \t, \n or \r.
      case "$ws" in
        trailing-space) awk 'NR == 4 { $0 = $0 " " } 1' "$f" ;;
        tab) awk 'NR == 4 { sub(/^    /, "\t") } 1' "$f" ;;
        no-indent) awk 'NR == 4 { sub(/^    /, "") } 1' "$f" ;;
        next-line) awk 'NR == 5 { $0 = " " $0 } 1' "$f" ;;
        far-line) awk 'NR == 28 { $0 = $0 " " } 1' "$f" ;;
        blank-line) awk '1; NR == 4 { print "" }' "$f" ;;
        crlf) awk 'NR == 4 { $0 = $0 "\r" } 1' "$f" ;;
      esac > "$FX/ws.tmp" || fail "awk"
      mv "$FX/ws.tmp" "$f"
      h2
      ! git -C "$WORK" diff --quiet "$OLD_HEAD" "$NEW_HEAD" || fail "setup: H2 is H1"
      git -C "$WORK" diff --quiet -w --ignore-blank-lines "$OLD_HEAD" "$NEW_HEAD" \
        || fail "setup: H2 differs from H1 in more than white space"
      expect_no_carry
    ) || { echo "case: $ws" >&2; exit 1; }
  done
) || exit 1
exit 0
