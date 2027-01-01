# shellcheck shell=bash
# How the CI runs of a head stand on GitHub. Source it. Runs on macOS's bash 3.2.

# check_runs <head>: print each check run of <head>, one a line, as its state, conclusion, details_url and name, with
# the byte 037 between two fields. The state is going for a run that isn't completed, passed for one that ended
# success, neutral or skipped, and failed for any other. A field with no value is empty. Exit 1 when the runs can't be
# read.
check_runs() {
  local runs status conclusion url name state
  runs="$(gh api --paginate "repos/{owner}/{repo}/commits/$1/check-runs?per_page=100" \
    --jq '.check_runs[] | "\(.status)\u001f\(.conclusion // "")\u001f\(.details_url // "")\u001f\(.name)"')" || return 1
  while IFS=$'\037' read -r status conclusion url name; do
    [ -n "$status" ] || continue
    if [ "$status" != completed ]; then state=going
    else
      case "$conclusion" in success | neutral | skipped) state=passed ;; *) state=failed ;; esac
    fi
    printf '%s\037%s\037%s\037%s\n' "$state" "$conclusion" "$url" "$name"
  done <<<"$runs"
}

# earlier_head <head> <branch>: print the head of a workflow run that GitHub lists for <branch> and that isn't <head>,
# or nothing when there's none. Exit 1 when the workflow runs can't be read.
earlier_head() {
  local shas
  shas="$(gh api -X GET --paginate "repos/{owner}/{repo}/actions/runs" -f branch="$2" -f per_page=100 \
    --jq '.workflow_runs[].head_sha')" || return 1
  grep -vxF -e "$1" -e "" <<<"$shas" | head -n 1
}
