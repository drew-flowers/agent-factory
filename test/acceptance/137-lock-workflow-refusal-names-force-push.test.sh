#!/usr/bin/env bash
# #137: Given a refusal from the lock workflow that says to start the branch again, when `lock-tests.sh <N>` prints
# it, then its output also names `--force-with-lease` and the branch.
# lock-tests.sh refuses before it asks for a first lock that the real workflow would refuse, so here a stand-in
# workflow replies to the lock comment with a refusal in the real workflow's words. The cases: each of the real
# workflow's two first-lock refusals, the same for a base of milestone-2, a reply with CRLF line ends, and one in
# lower case. lock-tests.sh exits 1 and prints the refusal, and one line of its output holds --force-with-lease
# and the branch's name.
# Each case starts from the saved fixture "repo": a repo with AUTO_MERGE on, a branch milestone-2, and the
# stand-in workflow, which posts the text of $FX/refusal.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/137-lib.sh"

# run_case <name> <refusal>: from the fixture, the stand-in replies with <refusal> to the lock comment.
run_case() {
  fx_restore repo
  printf '%s' "$2" > "$FX/refusal"
  export FAKE_GH_ACTIONS="$FX/refuse.yml"
  case "$1" in milestone) fx_issue_branch 5 milestone-2; in_milestone 2 ;; *) fx_issue_branch 5 ;; esac
  fx_write_test 5 'exit 0 # new'
  FACTORY_LOCK_WAIT=30 fx_lock 5
  expect_status 1
  [ "$(fx_comments 5 | wc -l)" -eq 2 ] || fail "setup: expected the lock comment and the refusal: $(fx_comments 5)"
  expect_output "$(head -n 1 "$FX/refusal" | tr -d '\r')"
  expect_force_push
}

fx_repo main on
fx_branch milestone-2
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

sha=0123456789abcdef0123456789abcdef01234567
again='Start the branch again from `main`, and lock the tests before you commit any code.'
( run_case first "factory-lock refused: the tests must come before the code, and $sha isn't one commit on top of \`main\`. $again" ) \
  || { echo "case: first" >&2; exit 1; }
( run_case files "factory-lock refused: a first lock's commit may change only files in \`test/acceptance\`, and $sha changes others. $again" ) \
  || { echo "case: files" >&2; exit 1; }
( run_case milestone "factory-lock refused: the tests must come before the code, and $sha isn't one commit on top of \`milestone-2\`. Start the branch again from \`milestone-2\`, and lock the tests before you commit any code." ) \
  || { echo "case: milestone" >&2; exit 1; }
( run_case crlf "factory-lock refused: the tests must come before the code, and $sha isn't one commit on top of \`main\`."$'\r\n'"$again"$'\r\n' ) \
  || { echo "case: crlf" >&2; exit 1; }
( run_case lower "factory-lock refused: the tests must come before the code. start the branch again from main." ) \
  || { echo "case: lower" >&2; exit 1; }
exit 0
