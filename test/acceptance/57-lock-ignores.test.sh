#!/usr/bin/env bash
# #57: Given one of these, when the script runs, then it creates no tag and posts no reply:
# - a comment on a pull request
# - an edited or deleted comment
# - a comment whose first line doesn't start with `factory-lock:`
# Each comment names a real commit and comes from an author with write access, so only the rule stops it.
# First lines that don't start with factory-lock: include it later in the line, a leading space, other case,
# and factory-lock: on the second line.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue 5
fx_permission builder write
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g push -q origin "$BRANCH"
sha="$(git -C "$WORK" rev-parse HEAD)"
fx_state '.pulls["5"] = {number: 5, state: "open", draft: false, body: "", merged: false, head: {ref: "x", sha: "x"}, base: {ref: "main"}}'

check() {
  fx_lock_workflow
  [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "$1: the script created a tag"
  [ -z "$(fx_comments 5)" ] || fail "$1: the script posted: $(fx_comments 5)"
}
fx_lock_event created 5 builder "factory-lock: $sha" pr; check "a comment on a PR"
fx_lock_event edited 5 builder "factory-lock: $sha"; check "an edited comment"
fx_lock_event deleted 5 builder "factory-lock: $sha"; check "a deleted comment"
for body in "please factory-lock: $sha" " factory-lock: $sha" "Factory-Lock: $sha" "FACTORY-LOCK: $sha" \
            "$(printf 'locking now\nfactory-lock: %s' "$sha")" "factory-lock $sha" ""; do
  fx_lock_event created 5 builder "$body"
  check "the comment $(printf %q "$body")"
done
exit 0
