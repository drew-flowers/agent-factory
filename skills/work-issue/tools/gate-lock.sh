# shellcheck shell=bash
# The gate's judgement of the lock of issue $n, for each kind of issue. merge-gate.sh sources it. Runs on macOS's
# bash 3.2.
# Its first command names the variables that it shares with merge-gate.sh, which shellcheck can't follow.

: "${base-}" "${head-}" "${held-}" "${known-}" "${labels-}" "${n-}" "${newest-}" "${owner_only-}" "${passed-}" "${results-}"

# without_lock: for an issue with no lock tag on origin, set kind, the kind of the issue, as its labels say: prose or
# refactor. Without such a label, it stays locked. Reads $labels.
without_lock() {
  if grep -qx 'factory:no-lock' <<<"$labels"; then kind=prose
  elif grep -qx 'factory:refactor' <<<"$labels"; then kind=refactor
  fi
}

# tests_due_<kind>: whether the check's results must hold a pass for each test in $held, the kind's list. Reads
# $passed and $results. A refactor's tests must pass also when the check failed or wrote no results.
tests_due_locked() { [ -n "$passed" ] && [ -s "$results" ]; }
tests_due_prose() { return 1; }
tests_due_refactor() { return 0; }

# lockref <name>: origin's lock tag of that name, by the full name of the gate's ref for it, or nothing. Reads $locks.
lockref() {
  if git rev-parse -q --verify "$locks/$1^{commit}" >/dev/null 2>&1; then echo "$locks/$1"; fi
}

# on_base: the first lock's parent is a commit of the base. Reads $base_lock.
on_base() { git merge-base --is-ancestor "$base_lock^" "origin/$base"; }

# changed_blobs <commit>: the commit's change against the base: each changed file's mode and blob, before and after.
changed_blobs() {
  local from
  from="$(git merge-base "origin/$base" "$1")" || return 1
  git diff --raw --no-renames --no-abbrev -z "$from" "$1"
}

# same_change <commit> <commit>: the two commits make the same change, and it isn't empty.
same_change() {
  local a b r=1
  a="$(mktemp)"; b="$(mktemp)"
  if changed_blobs "$1" > "$a" && changed_blobs "$2" > "$b" && [ -s "$a" ] && cmp -s "$a" "$b"; then r=0; fi
  rm -f "$a" "$b"; return "$r"
}

# read_locks: read origin's lock tags of issue $n. Sets locks, the prefix of the gate's refs for them, which the exit
# of the script deletes; tag, the first lock's name; base_lock, its ref, or nothing; amends, the amendments' names,
# oldest first; newest, the name of the newest lock, or "none"; and known, each name that a verdict can give, or
# nothing for an issue with no lock. For an issue with no lock tag, it sets kind, as without_lock does.
read_locks() {
  local run amendments="" newest_lock=""
  run="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
  [[ "$run" =~ ^[0-9a-f]{32}$ ]] || { echo "can't name the refs for the lock tags of PR $PR" >&2; exit 1; }
  locks="refs/factory/locks/$run"
  trap 'git for-each-ref --format="delete %(refname)" "$locks/" | git update-ref --no-deref --stdin' EXIT
  fetch_lock_tags "$locks" || { echo "can't fetch the lock tags of PR $PR" >&2; exit 1; }
  read_issue_locks "$n" <<<"$(fetched_lock_names "$locks")"
  tag="acceptance/$n"; base_lock="$(lockref "$tag")"
  amends="$amendments"
  newest="${newest_lock:-$tag}"
  known="none"$'\n'"$tag"$'\n'"$amends"
  if [ -z "$newest_lock" ]; then
    without_lock
    [ "$kind" = locked ] || { newest=none; known=""; }
  fi
}

# judge_lock: judge the PR against the lock of issue $n, as read_locks sets it, or against the rules of its kind.
judge_lock() {
  local t notcommit=""
  for t in $tag $amends; do
    if git rev-parse -q --verify "$locks/$t" >/dev/null && ! git rev-parse -q --verify "$locks/$t^{commit}" >/dev/null 2>&1
    then add_refusal "lock tag $t on origin isn't a commit"; notcommit=1
    fi
  done
  [ -n "$notcommit" ] || "judge_$kind"
}

# judge_locked: judge the PR against the lock. Sets held, the files of locked tests that the check must pass.
judge_locked() {
  if [ -z "$base_lock" ]; then
    add_refusal "no acceptance tests locked ($tag is missing)"
  else
    refs="$base_lock"; for a in $amends; do refs="$refs $(lockref "$a")"; done
    latest="${refs##* }"
    [ "$(grep -c . <<<"$amends")" -le "$MAX_AMENDMENTS" ] || add_refusal "acceptance tests amended more than twice: escalate"
    if [ -z "$(git -c core.quotePath=false diff --name-only "$base_lock^" "$base_lock" -- "$ACCEPTANCE_DIR")" ]; then
      add_refusal "$tag adds no acceptance tests"
    elif ! { on_base || { [ "$(git rev-parse --is-shallow-repository)" = true ] \
                          && git fetch -q --no-tags --unshallow origin "$base" 2>/dev/null && on_base; }; } \
        || ! outside_acceptance "$base_lock" --quiet; then
      add_refusal "the tests weren't locked before the code: $tag isn't one commit on top of $base that changes only files in $ACCEPTANCE_DIR"
    else
      first="$(git rev-list --first-parent "$head" "^origin/$base" | tail -n 1)"
      if [ -z "$first" ] || ! same_change "$first" "$base_lock^{commit}"; then
        add_refusal "the first commit of the branch isn't the first lock: ${first:-the branch has none}, not $tag or a commit with its patch"
      fi
    fi
    locked="$(for t in $refs; do git -c core.quotePath=false diff --name-only "$t^" "$t" -- "$ACCEPTANCE_DIR"; done | sort -u)"
    held="$(while IFS= read -r f; do [ -n "$f" ] && git cat-file -e "$latest:$f" 2>/dev/null && printf '%s\n' "$f"; done <<<"$locked")"
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      [ "$(git rev-parse -q --verify "$latest:$f")" = "$(git rev-parse -q --verify "$head:$f")" ] \
        || add_refusal "locked test changed: $f"
    done <<<"$locked"
    while IFS= read -r f; do
      [ -z "$f" ] || grep -qxF "$f" <<<"$locked" || add_refusal "changes an acceptance test it doesn't own: $f"
    done <<<"$(git -c core.quotePath=false diff --name-only "origin/$base...$head" -- "$ACCEPTANCE_DIR")"
  fi
}

# judge_prose: judge the PR of an issue with no lock, which changes only prose. It has no test that must pass.
judge_prose() {
  local f accept="" other=""
  while IFS= read -r -d '' f; do
    if in_acceptance "$f"; then accept="$accept$f "
    else case "$f" in *.md | "${EVALS_DIR%/}"/*) ;; *) other="$other$f " ;; esac
    fi
  done < <(git diff --no-renames --name-only -z "origin/$base...$head")
  [ -z "$accept" ] \
    || add_refusal "issue #$n has no locked tests, so its PR can't change files in ACCEPTANCE_DIR ($ACCEPTANCE_DIR): ${accept% }"
  [ -z "$other" ] \
    || add_refusal "issue #$n needs locked tests: its PR changes files that aren't Markdown or in EVALS_DIR ($EVALS_DIR): ${other% }"
}

# judge_refactor: judge what the PR of a refactor does to ACCEPTANCE_DIR. Each file there that it adds, changes or
# removes, and each path that it moves a file from or to, must be a named test of the issue, or the gate refuses. A
# change to a named test goes to the owner, into a milestone branch too. Sets held, each file in ACCEPTANCE_DIR at the
# head, which the check must pass.
judge_refactor() {
  local body named=() line status from to path p hit changed=""
  body="$(issue_section 'Locked tests')" || exit 1
  while IFS= read -r line; do named+=("$line"); done < <(named_tests <<<"$body")
  while IFS= read -r -d '' status && IFS= read -r -d '' from; do
    to="$from"
    case "$status" in R*) IFS= read -r -d '' to ;; esac
    in_acceptance "$from" || in_acceptance "$to" || continue
    for path in "$from" "$to"; do
      [ "$path" = "$from" ] || in_acceptance "$path" || continue
      hit=""
      for p in ${named[@]+"${named[@]}"}; do [ "$p" != "$path" ] || hit=1; done
      if [ -z "$hit" ]; then
        add_refusal "issue #$n is a refactor, and its ## Locked tests doesn't name a file that its PR changes in ACCEPTANCE_DIR or moves there: $path"
      elif [[ " $changed" != *" $path "* ]]; then
        changed="$changed$path "
      fi
      [ "$from" != "$to" ] || break
    done
  done < <(git diff -M --name-status -z "origin/$base...$head")
  [ -z "$changed" ] \
    || { add_owner_reason "issue #$n is a refactor that changes a locked test: ${changed% }"; owner_only=1; }
  held="$(git ls-tree -r -z --name-only "$head" -- "$ACCEPTANCE_DIR" | LC_ALL=C tr '\000' '\n')"
}
