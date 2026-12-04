#!/usr/bin/env bash
# ci-wait.sh <pr>: wait while CI runs on the PR's head commit, then say how it ended.
#   exit 0  every run ended success, neutral or skipped, or there are no runs
#   exit 1  a run ended any other way, such as failure or cancelled: a line names each one and its conclusion,
#           with its details_url if it has one, so a builder can open or re-run it
#   exit 2  runs were still going after FACTORY_CI_WAIT seconds (default 1800): a line names each one
#   exit 3  FACTORY_CI_WAIT or FACTORY_CI_POLL isn't a whole number of seconds
# FACTORY_CI_POLL sets the seconds between looks (default 20). Run it in the repo's clone.
set -u
PR="${1:?usage: ci-wait.sh <pr>}"
WAIT="${FACTORY_CI_WAIT:-1800}"; POLL="${FACTORY_CI_POLL:-20}"
for v in "FACTORY_CI_WAIT=$WAIT" "FACTORY_CI_POLL=$POLL"; do
  [[ "${v#*=}" =~ ^[0-9]+$ ]] || { echo "${v%%=*} must be a whole number of seconds, not: ${v#*=}" >&2; exit 3; }
done
WAIT=$((10#$WAIT)); POLL=$((10#$POLL)) # 10#, so a leading zero doesn't make it octal
[ "$POLL" -gt 0 ] || POLL=1
R="repos/{owner}/{repo}"
start=$SECONDS
while :; do
  head="$(gh api "$R/pulls/$PR" --jq .head.sha)" || { echo "ci-wait: can't read PR #$PR" >&2; exit 1; }
  # A unit separator, not a tab: read collapses tabs, and a run still going has an empty conclusion.
  runs="$(gh api --paginate "$R/commits/$head/check-runs?per_page=100" \
    --jq '.check_runs[] | "\(.status)\u001f\(.conclusion // "")\u001f\(.details_url // "")\u001f\(.name)"')" \
    || { echo "ci-wait: can't read the CI runs of $head" >&2; exit 1; }
  going=(); failed=()
  while IFS=$'\037' read -r st con url name; do
    [ -n "$st" ] || continue
    if [ "$st" != completed ]; then going+=("$name")
    else
      case "$con" in success | neutral | skipped) ;; *) failed+=("$name ($con)${url:+ $url}") ;; esac
    fi
  done <<<"$runs"
  if [ ${#failed[@]} -gt 0 ]; then
    printf 'CI failed: %s\n' "${failed[@]}"
    exit 1
  fi
  if [ ${#going[@]} -eq 0 ]; then
    echo "CI passed on $head"
    exit 0
  fi
  if [ $((SECONDS - start)) -ge "$WAIT" ]; then
    printf 'CI still running: %s\n' "${going[@]}"
    exit 2
  fi
  sleep "$POLL"
done
