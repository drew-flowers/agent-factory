#!/usr/bin/env bash
# #626: lock-tests.sh checks a commit of tests before it asks for its lock. The commits:
#   a  a first lock: HEAD, "Add acceptance tests for #5", is the only commit on top of the base
#   b  an amendment: HEAD, "Amend acceptance tests for #5", after the first lock and --amend
#   c  a first lock below code: a, then one code commit
# Nothing is staged, and origin has no tag for the lock that the commit asks for. The fake check does what $FX/mode
# says: "lint" reports fail shellcheck, "new" fails only issue 5's test, which each commit adds or changes, and
# "none" writes no results. Each case starts from the saved fixture of its commit, all of one repo.
source "$(dirname "$0")/../lib/factory.sh"

fx_repo main on
fx_check_script main "echo run >> '$FX/ran'
mode=\"\$(cat '$FX/mode' 2>/dev/null)\"
[ \"\$mode\" != none ] || exit 0
[ -n \"\${FACTORY_RESULTS:-}\" ] || exit 0
case \"\$mode\" in
  lint) echo 'fail shellcheck' ;;
  new) echo 'fail test/acceptance/5.test.sh' ;;
  *) echo 'pass README.md' ;;
esac > \"\$FACTORY_RESULTS\""
fx_issue_branch 5
fx_save start

fx_write_test 5 'exit 1'
fx_commit_here "Add acceptance tests for #5"
fx_save a
echo code > "$WORK/code.txt"
fx_commit_here "Implement #5"
fx_save c
fx_restore start
fx_write_test 5 'exit 1'
echo new > "$FX/mode"
fx_lock
expect_status 0
fx_lock --amend "the test is wrong"
expect_status 0
fx_write_test 5 'exit 1 # amended'
fx_commit_here "Amend acceptance tests for #5"
rm "$FX/mode" "$FX/ran"
fx_save b

mode() { echo "$1" > "$FX/mode"; }
runs() { if [ -f "$FX/ran" ]; then grep -c . "$FX/ran"; else echo 0; fi; }
# asks: the number of "factory-lock: <the commit>" comments on issue 5. The commit is $SHA.
asks() { fx_comments 5 | jq -r 'split("\n")[0]' | grep -cxF "factory-lock: $SHA" || true; }
posts() { fx_comments 5 | grep -c . || true; }
branches() { git -C "$ORIGIN" for-each-ref --format='%(objectname) %(refname)' refs/heads; }
# start <a|b|c>: restore the commit's fixture. Sets SHA to the commit of tests, and HEAD_SHA.
start() {
  fx_restore "$1"
  HEAD_SHA="$(git -C "$WORK" rev-parse HEAD)"
  SHA="$HEAD_SHA"
  [ "$1" != c ] || SHA="$(git -C "$WORK" rev-parse HEAD^)"
}

# refused: lock-tests.sh exits 1, posts no comment, and moves no branch on origin, nor the clone's HEAD.
refused() {
  local before comments
  before="$(branches)"; comments="$(posts)"
  fx_lock
  expect_status 1
  [ "$(posts)" = "$comments" ] || fail "it posted a comment: $(fx_comments 5)"
  [ "$(branches)" = "$before" ] || fail "origin's branches moved"
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$HEAD_SHA" ] || fail "the clone's HEAD moved"
}

# A failing check refuses each commit, and says how to undo it.
for c in a b c; do
  ( start "$c"; mode lint
    refused
    expect_output "fail shellcheck"
    expect_output "run lock-tests.sh again"
    if [ "$c" = c ]; then
      grep -qi 'start the branch again from' "$OUT" || fail "it doesn't say to start the branch again"
    else
      expect_output "git reset --soft HEAD^"
    fi
  ) || { echo "case: fail shellcheck, $c" >&2; exit 1; }
done

# After that command and a fix, the rerun locks a new commit.
for c in a b; do
  ( start "$c"; mode lint
    refused
    g reset -q --soft 'HEAD^'
    mode new
    fx_lock
    expect_status 0
    new="$(git -C "$WORK" rev-parse HEAD)"
    [ "$new" != "$SHA" ] || fail "no new commit"
    SHA="$new"
    [ "$(asks)" = 1 ] || fail "no comment for the new commit: $(fx_comments 5)"
  ) || { echo "case: rerun after the undo, $c" >&2; exit 1; }
done

# Origin's issue branch already holds the commit.
for c in a b; do
  ( start "$c"; mode lint
    g push -q origin "$BRANCH"
    refused
    expect_output "git reset --soft HEAD^"
    expect_output "git push --force-with-lease origin $BRANCH"
  ) || { echo "case: the commit is on origin, $c" >&2; exit 1; }
done

# Only a new test fails.
for c in a b c; do
  ( start "$c"; mode new
    fx_lock
    expect_status 0
    [ "$(runs)" = 1 ] || fail "the check ran $(runs) times"
    [ "$(asks)" = 1 ] || fail "no comment for $SHA: $(fx_comments 5)"
  ) || { echo "case: only a new test fails, $c" >&2; exit 1; }
done

# A check that writes no results.
( start a; mode none
  refused
  expect_output "the check reported no test results"
) || { echo "case: no results" >&2; exit 1; }

# The issue already has the request for the commit.
for c in a b c; do
  ( start "$c"; mode lint
    fx_state --arg b "factory-lock: $SHA" '.comments["5"] += [{id: 900, body: $b, user: {login: "builder"}}]'
    FAKE_GH_ACTIONS="" FACTORY_LOCK_WAIT=0 fx_lock
    expect_status 0
    [ "$(runs)" = 0 ] || fail "it ran the check"
  ) || { echo "case: already asked, $c" >&2; exit 1; }
done

# GitHub refuses to list the issue's comments.
for c in a b c; do
  ( start "$c"; mode new
    export FAKE_GH_FAIL='^GET .*/issues/5/comments'
    refused
    expect_output "run lock-tests.sh again"
    [ "$(runs)" = 0 ] || fail "it ran the check"
  ) || { echo "case: the comments can't be read, $c" >&2; exit 1; }
done
exit 0
