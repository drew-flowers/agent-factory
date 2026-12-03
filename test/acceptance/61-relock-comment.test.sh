#!/usr/bin/env bash
# #61: Given lock-tests.sh --amend "<reason>" and then lock-tests.sh with fixed tests, then the comment's first
# line is factory-lock: <the commit>. The following lines hold the reason, with no line that starts with
# Co-Authored-By:. It waits for the next tag acceptance/5.<k>.
# The reason has two lines and a Co-Authored-By: line, in another case too. With a workflow, the relock prints
# locked: acceptance/5.1. Without one, its warning names acceptance/5.1, the tag it waited for.
source "$(dirname "$0")/../lib/factory.sh"
reason="$(printf 'the setup leaks a temporary folder\nit needs a trap\nCo-Authored-By: Claude <noreply@anthropic.com>\n co-authored-by: Someone <a@b.c>')"
for workflow in on off; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    fx_write_test 5 'exit 0'
    fx_lock
    expect_status 0
    [ "$workflow" = on ] || export FAKE_GH_ACTIONS=""
    fx_lock --amend "$reason"
    expect_status 0
    fx_write_test 5 'exit 0 # fixed'
    FACTORY_LOCK_WAIT=3 fx_lock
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
