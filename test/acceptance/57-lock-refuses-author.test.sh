#!/usr/bin/env bash
# #57: Given an author whose permission is read or none, when the script runs, then it creates no tag. It posts a
# reply on issue 5 whose first line starts with `factory-lock refused:` and names the reason.
# "none" includes an author the repo doesn't know. The reason is more than the prefix: it says what's missing.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue 5
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g push -q origin "$BRANCH"
sha="$(git -C "$WORK" rev-parse HEAD)"
fx_permission reader read
fx_permission nobody none

for login in reader nobody stranger; do
  before="$(fx_comments 5 | wc -l)"
  fx_lock_event created 5 "$login" "factory-lock: $sha"
  fx_lock_workflow
  [ -z "$(fx_tag acceptance/5)" ] || fail "author $login: the script created acceptance/5"
  [ "$(fx_comments 5 | wc -l)" -eq $((before + 1)) ] || fail "author $login: expected one reply on issue 5"
  first="$(fx_comments 5 | tail -1 | jq -r . | head -1)"
  case "$first" in
    "factory-lock refused:"*) ;;
    *) fail "author $login: the reply's first line doesn't start with 'factory-lock refused:': $first" ;;
  esac
  reason="${first#factory-lock refused:}"
  [ -n "$(tr -d '[:space:]' <<<"$reason")" ] || fail "author $login: the reply names no reason: $first"
done
exit 0
