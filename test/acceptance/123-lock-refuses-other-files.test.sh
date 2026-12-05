#!/usr/bin/env bash
# #123: Given a `factory-lock:` comment for a first lock whose commit changes a file outside ACCEPTANCE_DIR, when
# the script runs, then it makes no tag and replies with "factory-lock refused:".
# The commit is one commit on top of the base, so only its files refuse it. With the tests, it adds a code file,
# adds a folder or a file whose name starts as ACCEPTANCE_DIR's does, deletes a file, moves a file into
# ACCEPTANCE_DIR, or changes a file's mode. Or it holds only a code file. In the last case, the config names
# another folder as ACCEPTANCE_DIR, so test/acceptance is outside it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    [ "$1" != other-dir ] || fx_set main ACCEPTANCE_DIR spec/locked
    fx_issue_branch 5
    fx_write_test 5 'exit 0'
    case "$1" in
      with-code) echo code > "$WORK/code.txt" ;;
      only-code) rm -rf "$WORK/test"; echo code > "$WORK/code.txt" ;;
      sibling-dir) mkdir -p "$WORK/test/acceptance-more"; echo 'exit 0' > "$WORK/test/acceptance-more/5.test.sh" ;;
      sibling-file) echo notes > "$WORK/test/acceptance.txt" ;;
      deletes) g rm -q README.md ;;
      renames) g mv README.md test/acceptance/README.md ;;
      mode) chmod +x "$WORK/README.md" ;;
      other-dir) ;;
    esac
    fx_commit_here "Add acceptance tests for #5"
    ask_lock
    expect_refused
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in with-code only-code sibling-dir sibling-file deletes renames mode other-dir; do run_case "$c"; done
exit 0
