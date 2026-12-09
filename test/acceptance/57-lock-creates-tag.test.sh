#!/usr/bin/env bash
# #57: Given a created comment on open issue 5 with the first line `factory-lock: <commit>`. Its author has write
# access, <commit> is a commit on origin, and origin has no tag acceptance/5. When the script runs, then origin
# has the tag acceptance/5 at <commit>.
# The commit is only on the issue branch, not on the default branch that the workflow's checkout holds.
# Authors with admin and maintain count as write access too. A comment with CRLF line ends, as a browser
# sends it, and a reason on later lines both lock.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g push -q origin "$BRANCH"
sha="$(git -C "$WORK" rev-parse HEAD)"

n=0
for case in "write|factory-lock: $sha" "admin|factory-lock: $sha" "maintain|$(printf 'factory-lock: %s\r\nwhy it was locked\r\n' "$sha")"; do
  n=$((n + 1))
  perm="${case%%|*}"; body="${case#*|}"
  fx_issue "$n"
  fx_permission builder "$perm"
  fx_lock_event created "$n" builder "$body"
  fx_lock_workflow
  expect_status 0
  [ "$(fx_tag "acceptance/$n")" = "$sha" ] || fail "author with $perm: origin has no tag acceptance/$n at $sha"
done
exit 0
