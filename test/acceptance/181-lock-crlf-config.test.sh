#!/usr/bin/env bash
# #181: The lock workflow reads .factory/config as the gate does, so a config whose lines end in CR LF, as a Windows
# checkout may commit it, gives the same settings: BASE_BRANCH from the default branch, and ACCEPTANCE_DIR from the
# trunk that it names.
# The default branch is master, and its config sets BASE_BRANCH=develop. develop's config sets ACCEPTANCE_DIR to
# spec/locked, and master's keeps test/acceptance. Both end their lines in CR LF. A first lock of a test in
# spec/locked, one commit on top of develop, gets the tag. One that also adds a code file is refused. Each copy.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/181-lib.sh"

# crlf <branch>: end each line of <branch>'s .factory/config in CR LF.
crlf() {
  fx_on "$1"
  awk '{ sub(/\r$/, ""); printf "%s\r\n", $0 }' "$WORK/.factory/config" > "$FX/config.tmp"
  mv "$FX/config.tmp" "$WORK/.factory/config"
  fx_commit "$1" "CR LF config on $1"
}

run_case() { # <workflow> <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_develop_repo
    fx_set develop ACCEPTANCE_DIR spec/locked
    crlf master; crlf develop
    git -C "$ORIGIN" show master:.factory/config | grep -q $'^BASE_BRANCH=develop\r$' || fail "setup: master's config"
    git -C "$ORIGIN" show develop:.factory/config | grep -q $'^ACCEPTANCE_DIR=spec/locked\r$' || fail "setup: develop's"
    fx_issue_branch 5 develop
    mkdir -p "$WORK/spec/locked"; echo 'exit 0' > "$WORK/spec/locked/5.test.sh"
    [ "$2" = tests ] || echo code > "$WORK/code.txt"
    fx_commit_here "Add acceptance tests for #5"
    ask_lock "$1"
    if [ "$2" = tests ]; then expect_locked acceptance/5; else expect_refused; fi
  ) || { echo "workflow: $1, case: $2" >&2; exit 1; }
}
for wf in "${LOCK_COPIES[@]}"; do
  for c in tests with-code; do run_case "$wf" "$c"; done
done
exit 0
