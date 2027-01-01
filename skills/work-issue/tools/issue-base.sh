# shellcheck shell=bash
# The base branch of an issue. Source it. Runs on macOS's bash 3.2.

# issue_base <issue> <trunk>: print the branch that the issue's PR targets: milestone-<M>, or <trunk> when the issue
# has no milestone. Exit with the status of the call that reads the issue.
issue_base() {
  local m s=0
  m="$(gh api "repos/{owner}/{repo}/issues/$1" --jq '.milestone.number // empty')" || s=$?
  if [ -n "$m" ]; then echo "milestone-$m"; else echo "$2"; fi
  return "$s"
}
