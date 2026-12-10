#!/usr/bin/env bash
# #218: Given a call to GitHub that fails, then the script prints "<script>: GitHub call failed: <METHOD> <path>", as
# counts.sh does, and exits 2. It prints no number on standard output, and a failed call that comes first stops the
# script before it makes a later one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
add_issue 1 open "Queue" factory:needs-refinement
add_issue 2 open "Ready" factory:ready risk:low

# fails <script> <FAKE_GH_FAIL regex> <message regex after "GitHub call failed: "> <command and arguments>
fails() {
  local script="$1" fail_on="$2" message="$3"; shift 3
  : > "$FAKE_GH_LOG"
  FAKE_GH_FAIL="$fail_on" in_clone "$(body_of 'text')" bash "$TOOLS/$script" "$@"
  expect_status 2
  grep -qE "^$script: GitHub call failed: $message\$" "$FX/stderr" \
    || fail "$script $*: the message isn't the one wanted: $(cat "$FX/stderr")"
  [ ! -s "$FX/stdout" ] || fail "$script $*: printed on standard output: $(<"$FX/stdout")"
}

fails queue.sh '^POST .*/issues$' 'POST repos/\{owner\}/\{repo\}/issues' new --source run "Title"
expect "issues" "$(n_issues)" 2
fails queue.sh '^(GET|POST) .*/labels' '(GET|POST) repos/\{owner\}/\{repo\}/labels.*' new --source run "Title"
expect "issues" "$(n_issues)" 2
fails queue.sh '^GET .*/issues\?' 'GET repos/\{owner\}/\{repo\}/issues\?.*' list
fails queue.sh '^PATCH .*/issues/1$' 'PATCH repos/\{owner\}/\{repo\}/issues/1' update 1
expect "body" "$(jq -r '.issues["1"].body' "$FAKE_GH_STATE")" "body 1"
fails queue.sh '^PATCH .*/issues/1$' 'PATCH repos/\{owner\}/\{repo\}/issues/1' close 1
expect "state" "$(jq -r '.issues["1"].state' "$FAKE_GH_STATE")" open
fails queue.sh '^GET .*/issues/1$' 'GET repos/\{owner\}/\{repo\}/issues/1' update 1
fails issue.sh '^POST .*/issues$' 'POST repos/\{owner\}/\{repo\}/issues' new --risk low "Title"
fails issue.sh '^PATCH .*/issues/2$' 'PATCH repos/\{owner\}/\{repo\}/issues/2' edit 2 --risk high
fails issue.sh '^POST .*/issues/2/comments$' 'POST repos/\{owner\}/\{repo\}/issues/2/comments' replace 2 1
expect "state" "$(jq -r '.issues["2"].state' "$FAKE_GH_STATE")" open
fails issue.sh '^PATCH .*/issues/2$' 'PATCH repos/\{owner\}/\{repo\}/issues/2' replace 2 1
fails issue.sh '^DELETE .*/issues/2/labels/factory:ready$' 'DELETE repos/\{owner\}/\{repo\}/issues/2/labels/factory:ready' unready 2
expect "labels" "$(labels_csv 2)" factory:ready,risk:low,
fails milestone.sh '^POST .*/milestones$' 'POST repos/\{owner\}/\{repo\}/milestones' new "Title" "Description"
expect "milestones" "$(jq '.milestones | length' "$FAKE_GH_STATE")" 0
fails milestone.sh '^PATCH .*/milestones/3$' 'PATCH repos/\{owner\}/\{repo\}/milestones/3' close 3
exit 0
