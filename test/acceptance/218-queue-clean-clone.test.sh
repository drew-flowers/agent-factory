#!/usr/bin/env bash
# #218: Given a clean clone, when queue.sh new and queue.sh update <N> run, then git status --porcelain prints
# nothing: the scripts leave no file in the clone, not even one that .gitignore hides. The same holds for the other
# commands of the three scripts.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
status_clean() {
  expect "git status after $1" "$(git -C "$WORK" status --porcelain --ignored)" ""
  expect "files after $1" "$(find "$WORK" -path "$WORK/.git" -prune -o -type f -print | wc -l | tr -d ' ')" \
    "$(git -C "$WORK" ls-files | wc -l | tr -d ' ')"
}
status_clean start
in_clone "$(body_of $'Design\nwith lines')" bash "$QUEUE" new --source owner "A design"
expect_status 0
status_clean "queue.sh new"
in_clone "$(body_of 'New design')" bash "$QUEUE" update 1
expect_status 0
status_clean "queue.sh update"
in_clone /dev/null bash "$QUEUE" list
expect_status 0
status_clean "queue.sh list"
in_clone "$(body_of 'ready body')" bash "$ISSUE" new --milestone 1 --risk low --type bug "An issue"
expect_status 0
status_clean "issue.sh new"
in_clone "$(body_of 'edited')" bash "$ISSUE" edit 2 --risk high
expect_status 0
status_clean "issue.sh edit"
in_clone /dev/null bash "$ISSUE" unready 2
expect_status 0
status_clean "issue.sh unready"
in_clone /dev/null bash "$ISSUE" replace 2 1
expect_status 0
status_clean "issue.sh replace"
in_clone /dev/null bash "$MILESTONE" new "A milestone" "Done when"
expect_status 0
status_clean "milestone.sh new"
in_clone /dev/null bash "$MILESTONE" close 1
expect_status 0
status_clean "milestone.sh close"
in_clone /dev/null bash "$QUEUE" close 1
expect_status 0
status_clean "queue.sh close"
exit 0
