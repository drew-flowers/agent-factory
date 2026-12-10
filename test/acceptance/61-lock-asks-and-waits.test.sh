#!/usr/bin/env bash
# #61: Given new tests on issue-5-x, when lock-tests.sh runs, then it commits them, pushes issue-5-x, and posts on
# issue 5 a comment whose first line is factory-lock: <the commit>. It pushes no tag and no acceptance/* branch.
# No workflow answers, so no tag appears, and FACTORY_LOCK_WAIT is 0. Origin refuses tag pushes, as a cloud
# session's proxy does, and the clone has no tag afterwards either.
# #61: Given the tag acceptance/5 appears on origin while lock-tests.sh waits, then it exits 0 and prints
# locked: acceptance/5.
# The tag appears at the first sleep after the comment, so a script that looks only once misses it. It prints no
# warning, and it stops waiting well before FACTORY_LOCK_WAIT runs out.
# #61: Given neither a tag nor a refusal within FACTORY_LOCK_WAIT seconds, then lock-tests.sh prints a warning
# that names the missing tag, and exits 0.
# "A warning": a line with "warn" in it, any case, that names acceptance/5. A later comment that only mentions
# "factory-lock refused:" without starting with it isn't a refusal: it comes at the first sleep. lock-tests.sh
# waits about FACTORY_LOCK_WAIT seconds, 2 here: at least that, and not much more. Each sleep lasts 1 second, so
# that the wait is short but real.
# #61: Given a reply on issue 5 that starts with "factory-lock refused:" and comes after lock-tests.sh's comment,
# then it exits 1 and prints the reply.
# The reply is the lock workflow's own, because the builder has no write access. A refusal from before the
# comment doesn't count: with it there and a workflow that tags the commit, lock-tests.sh exits 0.
# Each case starts from one saved repo: the issue branch with a new test, not committed.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/61-lib.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_save new-tests

( fx_reject_tags
  FAKE_GH_ACTIONS="" FACTORY_LOCK_WAIT=0 fx_lock
  expect_status 0
  sha="$(git -C "$WORK" rev-parse HEAD)"
  git -C "$WORK" cat-file -e "$sha:test/acceptance/5.test.sh" 2>/dev/null || fail "HEAD doesn't hold the tests"
  [ -z "$(git -C "$WORK" status --porcelain -- test/acceptance)" ] || fail "the tests aren't committed"
  [ "$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH")" = "$sha" ] || fail "origin's $BRANCH isn't $sha"
  [ "$(fx_comments 5 | wc -l | tr -d ' ')" = 1 ] || fail "expected one comment on issue 5, got: $(fx_comments 5)"
  first="$(fx_comments 5 | jq -r . | head -n 1)"
  [ "$first" = "factory-lock: $sha" ] || fail "the comment's first line is '$first', not 'factory-lock: $sha'"
  [ -z "$(git -C "$ORIGIN" for-each-ref refs/tags)" ] || fail "origin has tags: $(git -C "$ORIGIN" for-each-ref refs/tags)"
  [ -z "$(git -C "$ORIGIN" for-each-ref 'refs/heads/acceptance/*' refs/heads/acceptance)" ] \
    || fail "origin has an acceptance/* branch: $(git -C "$ORIGIN" for-each-ref refs/heads/acceptance)"
  [ -z "$(git -C "$WORK" tag -l)" ] || fail "the clone has tags: $(git -C "$WORK" tag -l)"
) || { echo "in the case: posts the comment" >&2; exit 1; }

( fx_restore new-tests
  fake_sleep 'sha="$(jq -r '\''.comments["5"][]?.body'\'' "$FAKE_GH_STATE" | sed -n "s/^factory-lock: //p" | head -n 1)"
[ -z "$sha" ] || git -C "$ORIGIN" tag acceptance/5 "$sha" >/dev/null 2>&1'
  start=$SECONDS
  PATH="$FX/fake-sleep:$PATH" FAKE_GH_ACTIONS="" FACTORY_LOCK_WAIT=40 fx_lock
  took=$((SECONDS - start))
  expect_status 0
  expect_line "locked: acceptance/5"
  grep -qi warn "$OUT" && fail "lock-tests.sh warned though the tag appeared"
  [ -s "$FX/slept" ] || fail "setup: lock-tests.sh didn't sleep, so the tag never appeared while it waited"
  [ "$took" -lt 30 ] || fail "lock-tests.sh took ${took}s, so it didn't see the tag when it appeared"
  [ "$(fx_tag acceptance/5)" = "$(git -C "$WORK" rev-parse HEAD)" ] || fail "setup: the tag isn't at HEAD"
) || { echo "in the case: the tag appears while it waits" >&2; exit 1; }

( fx_restore new-tests
  fake_sleep '[ "$(wc -l < "'"$FX/slept"'")" -gt 1 ] \
  || printf "Note: a reply would start \"factory-lock refused:\"" | gh api repos/o/r/issues/5/comments -F body=@- >/dev/null
"$REAL_SLEEP" 1'
  start=$SECONDS
  PATH="$FX/fake-sleep:$PATH" FAKE_GH_ACTIONS="" FACTORY_LOCK_WAIT=2 fx_lock
  took=$((SECONDS - start))
  expect_status 0
  fx_comments 5 | grep -qF 'Note: a reply would start' || fail "setup: the note wasn't posted while lock-tests.sh waited"
  grep -i warn "$OUT" | grep -qF acceptance/5 || fail "no warning that names acceptance/5"
  [ "$took" -ge 1 ] || fail "lock-tests.sh waited ${took}s, not 2"
  [ "$took" -le 20 ] || fail "lock-tests.sh waited ${took}s, far more than 2"
) || { echo "in the case: no tag and no refusal" >&2; exit 1; }

( fx_restore new-tests
  fx_permission builder read
  FACTORY_LOCK_WAIT=30 fx_lock
  expect_status 1
  reply="$(fx_comments 5 | jq -r . | grep '^factory-lock refused:' | head -n 1)"
  [ -n "$reply" ] || fail "setup: the workflow posted no refusal. Comments: $(fx_comments 5)"
  expect_output "$reply"
) || { echo "in the case: the workflow refuses" >&2; exit 1; }

( fx_restore new-tests
  fx_state '.comments["5"] = [{id: 1, body: "factory-lock refused: an old refusal", user: {login: "github-actions[bot]"}}]'
  FACTORY_LOCK_WAIT=30 fx_lock
  expect_status 0
  expect_line "locked: acceptance/5"
) || { echo "with an old refusal before the comment" >&2; exit 1; }
exit 0
