#!/usr/bin/env bash
# #57: Given a <commit> that isn't 40 hex characters, or isn't a commit on origin, when the script runs, then it
# creates no tag. It posts a `factory-lock refused:` reply that names the reason.
# Not 40 hex: empty, short, 41 characters, a non-hex letter, upper case, a branch name, HEAD, main, a shell
# command, and a real commit with text after it. HEAD and main name commits on origin, so only the hex rule
# refuses them. Not on origin: a commit that exists only in the builder's clone, and an unknown hash.
# A tree's hash is on origin but isn't a commit.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue 5
fx_permission builder write
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g push -q origin "$BRANCH"
sha="$(git -C "$WORK" rev-parse HEAD)"
tree="$(git -C "$WORK" rev-parse 'HEAD^{tree}')"
fx_write_test 5 'exit 0 # local only'
fx_commit_here "Not pushed"
local_only="$(git -C "$WORK" rev-parse HEAD)"

upper="$(tr 'a-f' 'A-F' <<<"$sha")"
for c in "" "${sha:0:7}" "${sha}0" "${sha:0:39}g" "$upper" "$BRANCH" HEAD main "\$(touch $FX/pwned)" "$sha extra" \
         "$local_only" "0123456789abcdef0123456789abcdef01234567" "$tree"; do
  before="$(fx_comments 5 | wc -l)"
  fx_lock_event created 5 builder "factory-lock: $c"
  fx_lock_workflow
  [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "commit '$c': the script created a tag"
  [ ! -e "$FX/pwned" ] || fail "commit '$c': the script ran the comment's text"
  [ "$(fx_comments 5 | wc -l)" -eq $((before + 1)) ] || fail "commit '$c': expected one reply on issue 5"
  first="$(fx_comments 5 | tail -1 | jq -r . | head -1)"
  case "$first" in
    "factory-lock refused:"*) ;;
    *) fail "commit '$c': the reply's first line doesn't start with 'factory-lock refused:': $first" ;;
  esac
  [ -n "$(tr -d '[:space:]' <<<"${first#factory-lock refused:}")" ] || fail "commit '$c': the reply names no reason"
done
exit 0
