# shellcheck shell=bash
# How a script writes to GitHub. queue.sh, issue.sh, milestone.sh and ../../run-milestone/tools/file-counts.sh
# source this file. It sources github-read.sh and labels.sh.
#   exit 2  a call to GitHub failed; the message names it
# Runs on macOS's bash 3.2.
R="repos/{owner}/{repo}"
source "$(dirname "${BASH_SOURCE[0]}")/../../run-milestone/tools/github-read.sh"
source "$(dirname "${BASH_SOURCE[0]}")/labels.sh"

# call <METHOD> <path> [gh api arguments]: make one call, with the body in standard input if an argument reads it. On
# failure, it names the call, and returns 2.
call() {
  local method="$1" path="$2"
  shift 2
  gh api -X "$method" "$path" "$@" || { echo "$SELF: GitHub call failed: $method $path" >&2; return 2; }
}

# ensure_label <name>: create the label unless the repo has it, with the colour and the description of labels.sh.
ensure_label() {
  local names
  names="$(get "$R/labels?per_page=100" '.[].name')" || exit 2
  if printf '%s\n' "$names" | grep -qxF -- "$1"; then return 0; fi
  create_label "$1" > /dev/null || { echo "$SELF: GitHub call failed: POST $R/labels" >&2; exit 2; }
}
