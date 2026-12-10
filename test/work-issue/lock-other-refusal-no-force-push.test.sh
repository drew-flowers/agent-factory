#!/usr/bin/env bash
# Only a lock refusal that says to start the branch again gets the force-push instructions. Any other refusal is an
# escalation, so lock-tests.sh prints it and exits 1, and no line of its output names --force-with-lease.
# The cases: the real workflow's refusal of an author without write access, and stand-in replies in the words of
# the workflow's other refusals, one of which ends in "again" without saying to start the branch again.
# Each case starts from the saved fixture "repo": a repo with AUTO_MERGE on, and the stand-in workflow, which
# posts the text of $FX/refusal.
source "$(dirname "$0")/../lib/factory.sh"

# expect_no_force_push: no line of the output tells the builder to force-push.
expect_no_force_push() {
  if tr -d '\r' < "$OUT" | grep -qF -- --force-with-lease; then
    fail "the output names --force-with-lease: $(cat "$OUT")"
  fi
}

fx_repo main on
# The stand-in posts the refusal as the reply, as the real workflow's refuse() does.
cat > "$FX/refuse.yml" <<YML
name: factory-lock
on:
  issue_comment:
    types: [created]
jobs:
  lock:
    runs-on: ubuntu-latest
    steps:
      - name: Refuse
        run: |
          n="\$(jq -r .issue.number "\$GITHUB_EVENT_PATH")"
          gh api "repos/\$GITHUB_REPOSITORY/issues/\$n/comments" -F body=@- < "$FX/refusal" >/dev/null
YML
fx_save repo

( fx_restore repo
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_permission builder read
  FACTORY_LOCK_WAIT=30 fx_lock
  expect_status 1
  reply="$(fx_comments 5 | jq -r . | grep '^factory-lock refused:' | head -n 1)"
  [ -n "$reply" ] || fail "setup: the workflow posted no refusal. Comments: $(fx_comments 5)"
  expect_output "$reply"
  expect_no_force_push
) || { echo "case: no write access" >&2; exit 1; }

run_case() { # <name> <refusal>
  ( fx_restore repo
    printf '%s' "$2" > "$FX/refusal"
    export FAKE_GH_ACTIONS="$FX/refuse.yml"
    fx_issue_branch 5
    fx_write_test 5 'exit 0'
    FACTORY_LOCK_WAIT=30 fx_lock
    expect_status 1
    [ "$(fx_comments 5 | wc -l)" -eq 2 ] || fail "setup: expected the lock comment and the refusal: $(fx_comments 5)"
    expect_output "$(head -n 1 "$FX/refusal" | tr -d '\r')"
    expect_no_force_push
  ) || { echo "case: $1" >&2; exit 1; }
}
run_case not-pushed "factory-lock refused: 0123456789abcdef0123456789abcdef01234567 isn't a commit on origin. Push the issue branch first."
run_case comment-again "factory-lock refused: couldn't create acceptance/5. Another lock may have taken it: comment again."
run_case no-base "factory-lock refused: origin has no branch \`milestone-2\`, and issue #5's PR targets it."
exit 0
