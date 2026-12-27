#!/usr/bin/env bash
# milestone.sh <command>: the GitHub calls of /shape and /bug on milestones. Run it in the repo's clone.
#   new "<title>" "<description>"   create an open milestone, and print its number. The description may be empty.
#   close <M>                       close milestone M
# A title and a description reach GitHub as they are. Bytes that aren't valid UTF-8 are refused.
#   exit 0  done
#   exit 1  bad arguments; nothing was changed
#   exit 2  a call to GitHub failed; it names the call
# Runs on macOS's bash 3.2.
set -u
usage() {
  cat >&2 <<'EOF'
usage: milestone.sh new <title> <description>
       milestone.sh close <milestone number>
EOF
  exit 1
}
source "$(dirname "${BASH_SOURCE[0]}")/check-input.sh"
source "$(dirname "${BASH_SOURCE[0]}")/github-write.sh"
start_checks

[ $# -ge 1 ] || usage
cmd="$1"; shift
case "$cmd" in
  new)
    [ $# = 2 ] || usage
    check_title "$1"
    valid_text "$2" || refuse "the description isn't valid UTF-8"
    call POST "$R/milestones" -f title="$1" -f description="$2" --jq .number || exit 2
    ;;
  close)
    [ $# = 1 ] || usage
    check_number "$1" "the milestone number"
    call PATCH "$R/milestones/$1" -f state=closed --silent || exit 2
    ;;
  *) usage ;;
esac
