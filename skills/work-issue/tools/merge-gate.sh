#!/usr/bin/env bash
# Decide a PR with fixed rules, not a model. Reads .factory/config and .factory/check.sh from the trunk on origin,
# and runs the check on a clean checkout of the PR's head, so a PR can't change the rules that judge it.
# A PR for an issue in a milestone targets milestone-<M>. There, anything that would need the owner is a flag for
# the milestone review instead, and so is each line of the PR body that starts with "factory-choice:". The one
# exception is a refactor that changes a file in ACCEPTANCE_DIR: only the owner merges it.
# Each "factory-unrequested-rule:" line of the verdict's comment goes to the owner in the same way. Before a PR with
# one merges into a milestone branch, the gate posts the rules on the open milestone PR, if there is one.
#   merge-gate.sh <pr> [--dry-run]
# When the trunk holds the gate, each file in its skills/work-issue/tools must be in this gate's folder too, the same.
# FACTORY_GATE_RETRY_WAIT: the seconds between tries while GitHub's head of the PR differs from the fetched one.
# Default 3.
# A head with no check runs passes the CI rule only when no earlier head of the PR had a workflow run, which it reads
# as ci-wait.sh does: the runs that GitHub lists for the PR's branch.
# Exit status: 0 merged (or would merge, or merged already), 1 not ready or a call after the merge failed,
# 2 ready but needs the owner.
set -u
caller_msys="$(declare -p MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL 2>/dev/null)"
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
PR="${1:?usage: merge-gate.sh <pr> [--dry-run]}"; DRY="${2:-}"
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$(git rev-parse --show-toplevel)" || exit 1
own="skills/work-issue/tools"
default="$(git ls-remote --symref origin HEAD | awk '$1 == "ref:" && $3 == "HEAD" {sub("^refs/heads/", "", $2); print $2}')"
notrunk() { echo "GATE: NOT READY"; echo "- can't find the trunk: $1"; exit 1; }
[ -n "$default" ] || notrunk "origin's HEAD isn't readable"
git fetch -q --no-tags origin "+refs/heads/$default:refs/remotes/origin/$default" 2>/dev/null || notrunk "can't fetch $default"
trunk="$default"
if dconfig="$(git show "refs/remotes/origin/$default:.factory/config" 2>/dev/null)"; then
  set="$(set +u; eval "$(printf '%s\n' "$dconfig" | sed $'s/\r$//')" >/dev/null 2>&1; printf '%s' "${BASE_BRANCH-}")"
  [ -z "$set" ] || trunk="$set"
fi
if [ "$trunk" != "$default" ]; then
  git check-ref-format --branch "$trunk" >/dev/null 2>&1 || notrunk "BASE_BRANCH on $default isn't a branch name: $trunk"
  git ls-remote --exit-code --heads origin "refs/heads/$trunk" >/dev/null 2>&1 \
    || notrunk "BASE_BRANCH on $default names $trunk, but origin has no branch $trunk"
fi
R="repos/{owner}/{repo}"
pr_field() { gh api "$R/pulls/$PR" --jq "$1"; }
# list <path> <jq filter>: the filter's output for every page of the list at <path>, 100 a page.
list() { gh api --paginate "$1?per_page=100" --jq "$2"; }
base="$(pr_field .base.ref)"
branch="$(pr_field .head.ref)"
cantfetch() { echo "can't fetch PR $PR" >&2; exit 1; }
git fetch -q --no-tags origin "$trunk" "$base" || cantfetch
# head_src: what to fetch from origin for the PR's head: GitHub's pull ref, or, when GitHub didn't create it,
# the PR's head branch if the head is in this repo and the branch is on origin. A fork's branch isn't on origin.
# A merged PR may have neither, because the branch is deleted after the merge: then its head sha, which GitHub
# still serves. Fails when it's none of these.
head_src() {
  if git ls-remote --exit-code origin "refs/pull/$PR/head" >/dev/null 2>&1; then
    echo "refs/pull/$PR/head"
  elif [ "$(pr_field '(.head.repo.full_name // "") == .base.repo.full_name')" = true ] \
    && git ls-remote --heads origin "refs/heads/$branch" | awk -v r="refs/heads/$branch" '$2 == r { f = 1 } END { exit !f }'
  then
    echo "refs/heads/$branch"
  elif [ "$(pr_field .merged)" = true ]; then
    local sha
    sha="$(pr_field .head.sha)" && [ -n "$sha" ] && echo "$sha"
  else
    return 1
  fi
}
src="$(head_src)" || cantfetch
# fetch_head: fetch the PR's head from $src into refs/factory/pr-<PR>.
fetch_head() { git fetch -q --no-tags origin "+$src:refs/factory/pr-$PR"; }
fetch_head || cantfetch
# same <file> <rev:path>: the file is that blob byte for byte, or with every line ending in CRLF, as a
# Windows checkout may write it.
same() {
  local want r
  want="$(mktemp)"
  if git show "$2" > "$want" 2>/dev/null; then
    cmp -s "$1" "$want" || cmp -s "$1" <(awk '{ printf "%s\r\n", $0 }' "$want"); r=$?
  else
    r=1
  fi
  rm -f "$want"; return "$r"
}
cantread() { echo "GATE: NOT READY"; echo "- can't read $own/$1 beside this gate"; exit 1; }
# prove <file>: refuse unless this gate's copy of the file of its folder is the trunk's.
prove() {
  local mine="$tools/$1"
  [ "$1" != merge-gate.sh ] || mine="$tools/$(basename "${BASH_SOURCE[0]}")"
  same "$mine" "origin/$trunk:$own/$1" && return
  echo "GATE: NOT READY"
  echo "- this gate's $own/$1 isn't $trunk's copy: run the gate from a worktree of origin/$trunk"
  exit 1
}
holds_gate=""
! git cat-file -e "origin/$trunk:$own/merge-gate.sh" 2>/dev/null || holds_gate=1
if [ -n "$holds_gate" ] && git cat-file -e "origin/$trunk:$own/gate-files.sh" 2>/dev/null; then prove gate-files.sh; fi
. "$tools/gate-files.sh" || cantread gate-files.sh
if [ -n "$holds_gate" ]; then
  while IFS= read -r -d '' f; do prove "${f#"$own/"}"; done < <(gate_files "$trunk")
fi
for part in config.sh ci-runs.sh issue-locks.sh acceptance-tests.sh check-settings.sh issue-base.sh issue-section.sh \
  verdict-line.sh gate-issue.sh gate-lock.sh gate-owner.sh gate-verdict.sh gate-after-merge.sh; do
  . "$tools/$part" || cantread "$part"
done
config="$(git show "origin/$trunk:.factory/config")" || { echo "no .factory/config on $trunk" >&2; exit 1; }
unset ACCEPTANCE_TESTS DOCS_DIR SPECS_DIR ADRS_DIR SUPPRESSIONS EVALS_DIR
eval "$(printf '%s\n' "$config" | config_text)"
EVALS_DIR="${EVALS_DIR:-evals}"

for _ in 1 2 3 4 5; do
  head="$(pr_field .head.sha)"
  [ "$(git rev-parse "refs/factory/pr-$PR")" = "$head" ] && break
  sleep "${FACTORY_GATE_RETRY_WAIT:-3}"; fetch_head
done
fail=(); human=(); kind=locked; held=""; owner_only=""
: "${owner_only-}" "${labels-}" "${passed-}" "${flags-}"
add_refusal() { fail+=("$1"); }
add_owner_reason() { human+=("$1"); }
n=""; [[ "$branch" =~ ^issue-([0-9]+) ]] && n="${BASH_REMATCH[1]}"

# judge_shape: refuse unless the PR's body closes issue $n and its base is the branch that the issue belongs on. Sets
# labels, the issue's labels.
judge_shape() {
  local want
  pr_field '.body // ""' | grep -qiE "(closes|fixes|resolves) #$n\b" || add_refusal "PR body doesn't close #$n"
  labels="$(list "$R/issues/$n/labels" '.[].name')"
  want="$(issue_base "$n" "$trunk")"
  [ "$base" = "$want" ] || add_refusal "PR targets $base, but issue #$n belongs on $want"
}

rules=()
if [ "$(pr_field .merged)" = true ]; then
  if [ -n "$n" ]; then
    comments="$(marked_lines)" || { echo "can't read the comments of PR $PR" >&2; exit 1; }
    read -r _ _ judged _ <<<"$(verdict_lines <<<"$comments" | tail -n 1)"
    [ -z "$judged" ] || read_verdict "$judged" <<<"$comments"
    labels="$(list "$R/issues/$n/labels" '.[].name')" || { echo "can't read the labels of issue #$n" >&2; exit 1; }
    without_lock
    if [ "$kind" != locked ]; then
      tags="$(origin_tags)" || { echo "can't read the lock tags of issue #$n" >&2; exit 1; }
      read_issue_locks "$n" <<<"$(tag_names <<<"$tags")"
      [ -z "$newest_lock" ] || kind=locked
    fi
    owner_rules
    milestone_flags
    [ ${#flags[@]} -eq 0 ] || { echo "flags for the milestone review:"; printf -- '- %s\n' "${flags[@]}"; }
    if [ "$DRY" != --dry-run ]; then finish || exit 1; fi
  fi
  echo "GATE: ALREADY MERGED"; exit 0
fi

[ "$(pr_field .state)" = open ] || add_refusal "PR isn't open"
[ "$(pr_field .draft)" = false ] || add_refusal "PR is a draft"
[ "$(git rev-parse "refs/factory/pr-$PR")" = "$head" ] || add_refusal "fetched head doesn't match the PR"
git merge-base --is-ancestor "origin/$base" "$head" || add_refusal "branch is behind $base: rebase it"

if [ -z "$n" ]; then
  add_refusal "branch isn't named issue-<N>-..."
else
  judge_shape
  read_locks
  judge_lock
  judge_verdict
fi

if runs="$(check_runs "$head")"; then
  if [ -z "$runs" ]; then
    if ! earlier="$(earlier_head "$head" "$branch")"; then
      add_refusal "can't read the workflow runs of $branch"
    elif [ -n "$earlier" ]; then
      add_refusal "no CI ran on the head $head, though the earlier head $earlier had CI: push again"
    fi
  fi
  while IFS=$'\037' read -r state con _ name; do
    case "$state" in
      going) add_refusal "CI still running: $name" ;;
      failed) add_refusal "CI failed: $name ($con)" ;;
    esac
  done <<<"$runs"
else
  add_refusal "can't read the CI runs of $head"
fi

owner_rules

if [ ${#fail[@]} -eq 0 ]; then
  tmp="$(cd "$(mktemp -d)" && { pwd -W 2>/dev/null || pwd; })/pr-$PR"; script="$(mktemp)"
  git show "origin/$trunk:.factory/check.sh" > "$script"
  git worktree add -q --detach "$tmp" "$head"
  rdir="$(mktemp -d)"; results="$rdir/results"
  if (unset MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL; unset_check_settings; eval "$caller_msys"; FACTORY_RESULTS="$results" bash "$script" "$tmp") \
       > "$script.log" 2>&1; then
    echo "check: pass"; passed=1
    [ -s "$results" ] || add_refusal "the check reported no test results: it must write them to FACTORY_RESULTS"
  else
    add_refusal "check failed on a clean checkout"; tail -12 "$script.log"; passed=""
  fi
  if "tests_due_$kind"; then
    [ -e "$results" ] || : > "$results"
    LC_ALL=C tr -d '\r' < "$results" > "$rdir/clean"
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      is_acceptance_test "$f" || continue
      if LC_ALL=C grep -aqxF -- "fail $f" "$rdir/clean"; then add_refusal "locked test didn't pass: $f"
      elif ! LC_ALL=C grep -aqxF -- "pass $f" "$rdir/clean"; then add_refusal "locked test didn't run: $f"
      fi
    done <<<"$held"
  fi
  git worktree remove --force "$tmp"; rm -rf "$script" "$script.log" "$rdir"
fi

if [ ${#fail[@]} -gt 0 ]; then
  echo "GATE: NOT READY"; printf -- '- %s\n' "${fail[@]}"; exit 1
fi
milestone_flags
if [ ${#human[@]} -gt 0 ]; then
  echo "GATE: NEEDS OWNER"; printf -- '- %s\n' "${human[@]}"
  if [ "$DRY" != --dry-run ]; then
    gh api -X POST "$R/issues/$n/labels" -f 'labels[]=factory:needs-human' >/dev/null
    gh api -X POST "$R/issues/$PR/comments" -f body="Gate passed its checks but needs the owner: $(printf '%s; ' "${human[@]}")" >/dev/null
  fi
  exit 2
fi
[ ${#flags[@]} -eq 0 ] || { echo "flags for the milestone review:"; printf -- '- %s\n' "${flags[@]}"; }
if [ "$DRY" = --dry-run ]; then echo "GATE: WOULD MERGE into $base"; exit 0; fi
[ ${#rules[@]} -eq 0 ] || [ "$base" = "$trunk" ] || post_unrequested_rules
gh api -X PUT "$R/pulls/$PR/merge" -f merge_method=squash -f sha="$head" >/dev/null || { echo "merge failed" >&2; exit 1; }
gh api -X DELETE "$R/git/refs/heads/$branch" >/dev/null || echo "merged, but couldn't delete branch $branch" >&2
finish || exit 1
echo "GATE: MERGED into $base"
