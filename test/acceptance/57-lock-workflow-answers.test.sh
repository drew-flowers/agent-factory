#!/usr/bin/env bash
# #57: Given a created comment on open issue 5 with the first line `factory-lock: <commit>`. Its author has write
# access, <commit> is a commit on origin, and origin has no tag acceptance/5. When the script runs, then origin
# has the tag acceptance/5 at <commit>.
# The commit is only on the issue branch, not on the default branch that the workflow's checkout holds.
# Authors with admin and maintain count as write access too. A comment with CRLF line ends, as a browser
# sends it, and a reason on later lines both lock. Each of these locks is for its own issue, 1, 2 and 3.
# #57: Given the tag acceptance/5 exists, when the same comment arrives, then the script creates acceptance/5.1.
# Given acceptance/5.1 exists too, it creates acceptance/5.2. It never moves or deletes an existing tag.
# Each lock is at a new commit, so a moved tag would show. Tags of other issues, acceptance/50 and acceptance/5x,
# don't count as issue 5's.
# #57: Given one of these, when the script runs, then it creates no tag and posts no reply:
# - a comment on a pull request
# - an edited or deleted comment
# - a comment whose first line doesn't start with `factory-lock:`
# Each comment names a real commit and comes from an author with write access, so only the rule stops it.
# First lines that don't start with factory-lock: include it later in the line, a leading space, other case,
# and factory-lock: on the second line.
# #57: Given an author whose permission is read or none, when the script runs, then it creates no tag. It posts a
# reply on issue 5 whose first line starts with `factory-lock refused:` and names the reason.
# "none" includes an author the repo doesn't know. The reason is more than the prefix: it says what's missing.
# #57: Given a <commit> that isn't 40 hex characters, or isn't a commit on origin, when the script runs, then it
# creates no tag. It posts a `factory-lock refused:` reply that names the reason.
# Not 40 hex: empty, short, 41 characters, a non-hex letter, upper case, a branch name, HEAD, main, a shell
# command, and a real commit with text after it. HEAD and main name commits on origin, so only the hex rule
# refuses them. Not on origin: a commit that exists only in the builder's clone, and an unknown hash.
# A tree's hash is on origin but isn't a commit.
# Each rule starts from one saved repo: open issue 5, the builder with write access, and the issue branch with a
# test, pushed to origin.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue 5
fx_permission builder write
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g push -q origin "$BRANCH"
sha="$(git -C "$WORK" rev-parse HEAD)"
fx_save comment

# expect_refusal <case>: the last run created no tag, and posted one reply on issue 5, after $before replies,
# whose first line starts with `factory-lock refused:` and names a reason.
expect_refusal() {
  [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "$1: the script created a tag"
  [ "$(fx_comments 5 | wc -l)" -eq $((before + 1)) ] || fail "$1: expected one reply on issue 5"
  first="$(fx_comments 5 | tail -1 | jq -r . | head -1)"
  case "$first" in
    "factory-lock refused:"*) ;;
    *) fail "$1: the reply's first line doesn't start with 'factory-lock refused:': $first" ;;
  esac
  [ -n "$(tr -d '[:space:]' <<<"${first#factory-lock refused:}")" ] || fail "$1: the reply names no reason: $first"
}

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

fx_restore comment
git -C "$WORK" tag acceptance/5 "$sha" && git -C "$WORK" push -q origin refs/tags/acceptance/5 || fail "setup: tag"
git -C "$WORK" tag acceptance/50 "$sha" && git -C "$WORK" push -q origin refs/tags/acceptance/50 || fail "setup: tag"
git -C "$WORK" tag acceptance/5x "$sha" && git -C "$WORK" push -q origin refs/tags/acceptance/5x || fail "setup: tag"
shas=()
for k in 1 2; do
  fx_write_test 5 "exit 0 # fix $k"
  fx_commit_here "Amend acceptance tests for #5"
  g push -q origin "$BRANCH"
  shas[k]="$(git -C "$WORK" rev-parse HEAD)"
  fx_lock_event created 5 builder "$(printf 'factory-lock: %s\n\nthe test was wrong (%s)' "${shas[k]}" "$k")"
  fx_lock_workflow
  expect_status 0
  [ "$(fx_tag "acceptance/5.$k")" = "${shas[k]}" ] || fail "no tag acceptance/5.$k at ${shas[k]}"
done
[ "$(fx_tag acceptance/5)" = "$sha" ] || fail "acceptance/5 moved"
[ "$(fx_tag acceptance/5.1)" = "${shas[1]}" ] || fail "acceptance/5.1 moved"
[ "$(fx_tag acceptance/50)" = "$sha" ] || fail "acceptance/50 moved"
[ "$(fx_tag acceptance/5x)" = "$sha" ] || fail "acceptance/5x moved"
[ -z "$(fx_tag acceptance/5.3)" ] || fail "an extra tag acceptance/5.3"

fx_restore comment
fx_state '.pulls["5"] = {number: 5, state: "open", draft: false, body: "", merged: false, head: {ref: "x", sha: "x"}, base: {ref: "main"}}'
# ignored <case>: the last run created no tag and posted nothing.
ignored() {
  fx_lock_workflow
  [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "$1: the script created a tag"
  [ -z "$(fx_comments 5)" ] || fail "$1: the script posted: $(fx_comments 5)"
}
fx_lock_event created 5 builder "factory-lock: $sha" pr; ignored "a comment on a PR"
fx_lock_event edited 5 builder "factory-lock: $sha"; ignored "an edited comment"
fx_lock_event deleted 5 builder "factory-lock: $sha"; ignored "a deleted comment"
for body in "please factory-lock: $sha" " factory-lock: $sha" "Factory-Lock: $sha" "FACTORY-LOCK: $sha" \
            "$(printf 'locking now\nfactory-lock: %s' "$sha")" "factory-lock $sha" ""; do
  fx_lock_event created 5 builder "$body"
  ignored "the comment $(printf %q "$body")"
done

fx_restore comment
fx_permission reader read
fx_permission nobody none
for login in reader nobody stranger; do
  before="$(fx_comments 5 | wc -l)"
  fx_lock_event created 5 "$login" "factory-lock: $sha"
  fx_lock_workflow
  [ -z "$(fx_tag acceptance/5)" ] || fail "author $login: the script created acceptance/5"
  expect_refusal "author $login"
done

fx_restore comment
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
  [ ! -e "$FX/pwned" ] || fail "commit '$c': the script ran the comment's text"
  expect_refusal "commit '$c'"
done
exit 0
