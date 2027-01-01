# shellcheck shell=bash
# The form of an issue's branch: issue-<N>-<slug>. Source it. Runs on macOS's bash 3.2.

ISSUE_BRANCH_FORM='^issue-[0-9]+-'

# branch_issue <branch>: print the issue of the branch. Exit 1, printing nothing, when it isn't an issue's branch.
branch_issue() {
  local m
  [[ "$1" =~ $ISSUE_BRANCH_FORM ]] || return 1
  m="${BASH_REMATCH[0]#issue-}"
  echo "${m%-}"
}

# issue_branch_awk: print the awk function branch_issue(b), for the front of an awk program. It gives the issue of the
# branch b, or "" when b isn't an issue's branch.
issue_branch_awk() {
  printf 'function branch_issue(b) { return match(b, /%s/) ? substr(b, 7, RLENGTH - 7) : "" } ' "$ISSUE_BRANCH_FORM"
}
