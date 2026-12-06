#!/usr/bin/env bash
# ci-wait.sh <pr>: wait while CI runs on the PR's head commit, then say how it ended.
#   exit 0  every run ended success, neutral or skipped; or the repo has no active GitHub Actions workflow and the
#           head has no runs; or no run started on the head within FACTORY_CI_START seconds (default 120), which it
#           says with "no CI ran"
#   exit 1  a run ended any other way, such as failure or cancelled: a line names each one and its conclusion,
#           with its details_url if it has one, so a builder can open or re-run it
#   exit 2  runs were still going after FACTORY_CI_WAIT seconds (default 1800): a line names each one. Or, when
#           FACTORY_CI_WAIT is the shorter, no run had started yet
#   exit 3  FACTORY_CI_WAIT, FACTORY_CI_POLL or FACTORY_CI_START isn't a whole number of seconds
# Each of those settings means 999999999 seconds at most.
# Straight after a push, GitHub may not have created the new head's runs yet. So in a repo with an active workflow,
# no runs means CI hasn't started, not that it passed.
# FACTORY_CI_POLL sets the seconds between looks (default 20). Run it in the repo's clone.
set -u
PR="${1:?usage: ci-wait.sh <pr>}"
WAIT="${FACTORY_CI_WAIT:-1800}"; POLL="${FACTORY_CI_POLL:-20}"; START="${FACTORY_CI_START:-120}"
for v in "FACTORY_CI_WAIT=$WAIT" "FACTORY_CI_POLL=$POLL" "FACTORY_CI_START=$START"; do
  [[ "${v#*=}" =~ ^[0-9]+$ ]] || { echo "${v%%=*} must be a whole number of seconds, not: ${v#*=}" >&2; exit 3; }
done
# secs <digits>: the number of seconds. More than 9 digits after any leading zeros would overflow, and could wrap to
# a number that gives up at once, so they mean 999999999. 10#, so a leading zero doesn't make it octal.
secs() { local d="${1#"${1%%[!0]*}"}"; [ "${#d}" -le 9 ] || d=999999999; echo $((10#${d:-0})); }
WAIT="$(secs "$WAIT")"; POLL="$(secs "$POLL")"; START="$(secs "$START")"
[ "$POLL" -gt 0 ] || POLL=1
R="repos/{owner}/{repo}"
start=$SECONDS
has_ci="" # yes or no, once read
while :; do
  head="$(gh api "$R/pulls/$PR" --jq .head.sha)" || { echo "ci-wait: can't read PR #$PR" >&2; exit 1; }
  # A unit separator, not a tab: read collapses tabs, and a run still going has an empty conclusion.
  runs="$(gh api --paginate "$R/commits/$head/check-runs?per_page=100" \
    --jq '.check_runs[] | "\(.status)\u001f\(.conclusion // "")\u001f\(.details_url // "")\u001f\(.name)"')" \
    || { echo "ci-wait: can't read the CI runs of $head" >&2; exit 1; }
  going=(); failed=(); any=""
  while IFS=$'\037' read -r st con url name; do
    [ -n "$st" ] || continue
    any=1
    if [ "$st" != completed ]; then going+=("$name")
    else
      case "$con" in success | neutral | skipped) ;; *) failed+=("$name ($con)${url:+ $url}") ;; esac
    fi
  done <<<"$runs"
  if [ ${#failed[@]} -gt 0 ]; then
    printf 'CI failed: %s\n' "${failed[@]}"
    exit 1
  fi
  if [ -z "$any" ]; then
    if [ -z "$has_ci" ]; then
      active="$(gh api --paginate "$R/actions/workflows?per_page=100" \
        --jq '.workflows[] | select(.state == "active") | .id')" \
        || { echo "ci-wait: can't read the repo's workflows" >&2; exit 1; }
      if [ -n "$active" ]; then has_ci=yes; else has_ci=no; fi
    fi
    if [ "$has_ci" = no ]; then
      echo "CI passed on $head: no CI ran, and the repo has no active workflow"
      exit 0
    fi
    if [ $((SECONDS - start)) -ge "$START" ]; then
      echo "CI passed on $head: no CI ran within FACTORY_CI_START (${START}s), though the repo has an active workflow"
      exit 0
    fi
    if [ $((SECONDS - start)) -ge "$WAIT" ]; then
      echo "CI still running: no run has started yet on $head"
      exit 2
    fi
  elif [ ${#going[@]} -eq 0 ]; then
    echo "CI passed on $head"
    exit 0
  elif [ $((SECONDS - start)) -ge "$WAIT" ]; then
    printf 'CI still running: %s\n' "${going[@]}"
    exit 2
  fi
  sleep "$POLL"
done
