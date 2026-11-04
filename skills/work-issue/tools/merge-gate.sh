#!/usr/bin/env bash
# Decide a PR with fixed rules, not a model. Config and the check script come from origin/main,
# and the check runs on a clean checkout, so a PR can't weaken its own gate.
# A PR for an issue in a milestone targets milestone-<M>. There, anything that would need the owner
# is recorded as a flag for the milestone review instead, because the milestone PR into main waits for them.
#   merge-gate.sh <pr> [--dry-run]
# Exit status: 0 merged (or would merge), 1 not ready, 2 ready but needs the owner.
set -u
# Stop Git Bash rewriting ref:path arguments into Windows paths.
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
PR="${1:?usage: merge-gate.sh <pr> [--dry-run]}"; DRY="${2:-}"
cd "$(git rev-parse --show-toplevel)" || exit 1
q() { gh pr view "$PR" --json "$1" --jq "$2"; }
base="$(q baseRefName .baseRefName)"
git fetch -q --tags origin main "$base" "+refs/pull/$PR/head:refs/factory/pr-$PR" || { echo "can't fetch PR $PR" >&2; exit 1; }
source <(git show origin/main:.factory/config) || { echo "no .factory/config on main" >&2; exit 1; }

branch="$(q headRefName .headRefName)"
# GitHub's API can lag just after a push.
for _ in 1 2 3 4 5; do
  head="$(q headRefOid .headRefOid)"
  [ "$(git rev-parse "refs/factory/pr-$PR")" = "$head" ] && break
  sleep 3; git fetch -q origin "+refs/pull/$PR/head:refs/factory/pr-$PR"
done
fail=(); human=()
no() { fail+=("$1"); }
ask() { human+=("$1"); }

[ "$(q state .state)" = OPEN ] || no "PR isn't open"
[ "$(q isDraft .isDraft)" = false ] || no "PR is a draft"
[ "$(git rev-parse "refs/factory/pr-$PR")" = "$head" ] || no "fetched head doesn't match the PR"
git merge-base --is-ancestor "origin/$base" "$head" || no "branch is behind $base: rebase it"

n=""; [[ "$branch" =~ ^issue-([0-9]+) ]] && n="${BASH_REMATCH[1]}"
if [ -z "$n" ]; then
  no "branch isn't named issue-<N>-..."
else
  q body .body | grep -qiE "(closes|fixes|resolves) #$n\b" || no "PR body doesn't close #$n"
  labels="$(gh issue view "$n" --json labels --jq '.labels[].name')"
  m="$(gh issue view "$n" --json milestone --jq '.milestone.number // empty')"
  want=main; [ -n "$m" ] && want="milestone-$m"
  [ "$base" = "$want" ] || no "PR targets $base, but issue #$n belongs on $want"

  tag="acceptance/$n"
  if ! git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
    no "no acceptance tests locked ($tag is missing)"
  else
    # lock-tests.sh --amend relocks fixed tests as $tag.1, $tag.2; the verifier judges each amendment.
    amends="$(git tag -l "$tag.*" | sort -t. -k2 -n)"
    latest="$tag"; [ -z "$amends" ] || latest="$(tail -1 <<<"$amends")"
    [ "$(grep -c . <<<"$amends")" -le 2 ] || no "acceptance tests amended more than twice: escalate"
    [ -n "$(git diff --name-only "$tag^" "$tag" -- "$ACCEPTANCE_DIR")" ] || no "$tag adds no acceptance tests"
    locked="$(for t in "$tag" $amends; do git diff --name-only "$t^" "$t" -- "$ACCEPTANCE_DIR"; done | sort -u)"
    # Compare file contents, not history: rebasing rewrites the tagged commits.
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      [ "$(git rev-parse -q --verify "$latest:$f")" = "$(git rev-parse -q --verify "$head:$f")" ] || no "locked test changed: $f"
    done <<<"$locked"
    while IFS= read -r f; do
      [ -z "$f" ] || grep -qxF "$f" <<<"$locked" || no "changes an acceptance test it doesn't own: $f"
    done <<<"$(git diff --name-only "origin/$base...$head" -- "$ACCEPTANCE_DIR")"
  fi

  # A verdict counts for the head it names, or for an earlier head with the same patch: a rebase that
  # only moved the base changes the commit but not what the verifier judged. Context lines count, so a
  # rebase onto neighbouring changes needs a fresh verdict. The check below still runs on the new head.
  patch() { git diff "$(git merge-base "origin/$base" "$1")" "$1" | git patch-id --stable | awk '{print $1}'; }
  verdicts="$(q comments '.comments[].body' | tr -d '\r' | grep -E '^factory-verdict: [a-z]+ [0-9a-f]{40}$')"
  verdict="$(grep -E " $head$" <<<"$verdicts" | tail -1 | awk '{print $2}')"
  if [ -z "$verdict" ] && [ -n "$verdicts" ]; then
    now="$(patch "$head")"
    while read -r _ v sha; do
      git cat-file -e "$sha^{commit}" 2>/dev/null || git fetch -q origin "$sha" 2>/dev/null || continue
      [ "$(patch "$sha")" = "$now" ] && { verdict="$v"; echo "verdict carried from $sha: same patch"; break; }
    done < <(tac <<<"$verdicts")
  fi
  case "$verdict" in
    pass) ;;
    human) ask "verifier says this needs a person" ;;
    "") no "no verdict for $head: run verify-pr" ;;
    *) no "verifier said: $verdict" ;;
  esac

  [ "$base" != main ] || [ "$AUTO_MERGE" = on ] || ask "AUTO_MERGE is off"
  grep -qx 'risk:low' <<<"$labels" || ask "issue #$n isn't risk:low"
  grep -qx 'risk:high' <<<"$labels" && ask "issue #$n is risk:high"
fi

changed="$(git diff --name-only "origin/$base...$head")"
hit="$(grep -E "$PROTECTED" <<<"$changed" | tr '\n' ' ')"
[ -z "$hit" ] || ask "touches protected paths: $hit"
lines="$(git diff --numstat "origin/$base...$head" | grep -vE "$IGNORE_SIZE" | awk '$1 != "-" {s += $1 + $2} END {print s + 0}')"
[ "$lines" -le "$MAX_LINES" ] || ask "$lines changed lines is over the $MAX_LINES limit"

# Slowest, so last: skip it if the PR already can't pass.
if [ ${#fail[@]} -eq 0 ]; then
  tmp="$(cd "$(mktemp -d)" && { pwd -W 2>/dev/null || pwd; })/pr-$PR"; script="$(mktemp)"
  git show origin/main:.factory/check.sh > "$script"
  git worktree add -q --detach "$tmp" "$head"
  if bash "$script" "$tmp" > "$script.log" 2>&1; then echo "check: pass"; else
    no "check failed on a clean checkout"; tail -12 "$script.log"
  fi
  git worktree remove --force "$tmp"; rm -f "$script" "$script.log"
fi

if [ ${#fail[@]} -gt 0 ]; then
  echo "GATE: NOT READY"; printf -- '- %s\n' "${fail[@]}"; exit 1
fi
flags=()
if [ "$base" != main ] && [ ${#human[@]} -gt 0 ]; then flags=("${human[@]}"); human=(); fi
if [ ${#human[@]} -gt 0 ]; then
  echo "GATE: NEEDS OWNER"; printf -- '- %s\n' "${human[@]}"
  if [ "$DRY" != --dry-run ]; then
    gh issue edit "$n" --add-label factory:needs-human >/dev/null
    gh pr comment "$PR" --body "Gate passed its checks but needs the owner: $(printf '%s; ' "${human[@]}")" >/dev/null
  fi
  exit 2
fi
[ ${#flags[@]} -eq 0 ] || { echo "flags for the milestone review:"; printf -- '- %s\n' "${flags[@]}"; }
if [ "$DRY" = --dry-run ]; then echo "GATE: WOULD MERGE into $base"; exit 0; fi
gh pr merge "$PR" --squash --delete-branch --match-head-commit "$head" || { echo "merge failed" >&2; exit 1; }
gh issue edit "$n" --remove-label factory:review >/dev/null
if [ ${#flags[@]} -gt 0 ]; then
  gh issue edit "$n" --add-label factory:flagged >/dev/null
  gh pr comment "$PR" --body "factory-flags: $(printf '%s; ' "${flags[@]}")" >/dev/null
fi
# GitHub only closes issues for merges into the default branch.
[ "$base" = main ] || gh issue close "$n" --reason completed >/dev/null
echo "GATE: MERGED into $base"
