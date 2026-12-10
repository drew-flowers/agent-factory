#!/usr/bin/env bash
# #32: Given any commit that lock-tests.sh makes, its message has no line that starts with Co-Authored-By:.
# The commits: the first lock, acceptance/5, and an amendment, acceptance/5.1.
# #32: Given two amendments, when lock-tests.sh --amend runs, then it exits 1 and tells the builder to escalate.
# #61: Given lock-tests.sh --amend "<reason>" and then lock-tests.sh with fixed tests, then the comment's first
# line is factory-lock: <the commit>. The following lines hold the reason, with no line that starts with
# Co-Authored-By:. It waits for the next tag acceptance/5.<k>.
# The reason has two lines and a Co-Authored-By: line, in another case too. With a workflow, the relock prints
# locked: acceptance/5.1. Without one, its warning names acceptance/5.1, the tag it waited for, and
# FACTORY_LOCK_WAIT is 0.
# Each case starts from one saved repo whose tests lock-tests.sh locked as acceptance/5, with the workflow.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
fx_save locked

( fx_lock --amend "the test is wrong"
  expect_status 0
  fx_write_test 5 'exit 0 # fixed'
  fx_lock
  expect_status 0
  for lock in acceptance/5 acceptance/5.1; do
    sha="$(git -C "$ORIGIN" rev-parse -q --verify "refs/tags/$lock")" || fail "origin has no $lock"
    if git -C "$ORIGIN" log -1 --format=%B "$sha" | grep -qiE '^Co-Authored-By:'; then
      fail "the commit of $lock names a co-author: $(git -C "$ORIGIN" log -1 --format=%B "$sha")"
    fi
  done
) || { echo "in the case: no Co-Authored-By in lock commits" >&2; exit 1; }

( fx_restore locked
  for k in 1 2; do
    fx_lock --amend "amendment $k"
    expect_status 0
    fx_write_test 5 "exit 0 # amendment $k"
    fx_lock
    expect_status 0
  done
  git -C "$ORIGIN" rev-parse -q --verify refs/tags/acceptance/5.2 >/dev/null || fail "origin has no acceptance/5.2"
  fx_lock --amend "amendment 3"
  expect_status 1
  grep -qi escalate "$OUT" || fail "lock-tests.sh doesn't tell the builder to escalate"
) || { echo "in the case: a third amendment" >&2; exit 1; }

reason="$(printf 'the setup leaks a temporary folder\nit needs a trap\nCo-Authored-By: Claude <noreply@anthropic.com>\n co-authored-by: Someone <a@b.c>')"
for workflow in on off; do
  ( fx_restore locked
    [ "$workflow" = on ] || export FAKE_GH_ACTIONS="" FACTORY_LOCK_WAIT=0
    fx_lock --amend "$reason"
    expect_status 0
    fx_write_test 5 'exit 0 # fixed'
    fx_lock
    expect_status 0
    sha="$(git -C "$WORK" rev-parse HEAD)"
    body="$(fx_comments 5 | jq -r 'select(startswith("factory-lock: '"$sha"'"))')"
    [ -n "$body" ] || fail "no comment whose first line is factory-lock: $sha. Comments: $(fx_comments 5)"
    [ "$(head -n 1 <<<"$body")" = "factory-lock: $sha" ] || fail "the first line is $(head -n 1 <<<"$body")"
    rest="$(tail -n +2 <<<"$body")"
    grep -qxF "the setup leaks a temporary folder" <<<"$rest" || fail "the comment lacks the reason: $body"
    grep -qxF "it needs a trap" <<<"$rest" || fail "the comment lacks the reason's second line: $body"
    grep -qiE '^[[:space:]]*Co-Authored-By:' <<<"$body" && fail "the comment names a co-author: $body"
    if [ "$workflow" = on ]; then
      expect_line "locked: acceptance/5.1"
      [ "$(fx_tag acceptance/5.1)" = "$sha" ] || fail "setup: no tag acceptance/5.1 at $sha"
    else
      grep -i warn "$OUT" | grep -qF acceptance/5.1 || fail "no warning that names acceptance/5.1"
    fi
  ) || { echo "with the workflow $workflow" >&2; exit 1; }
done
exit 0
