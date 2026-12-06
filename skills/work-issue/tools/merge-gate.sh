#!/usr/bin/env bash
# Decide a PR with fixed rules, not a model. Config and the check script come from the trunk on origin, and the check runs on a clean checkout, so a PR can't weaken its own gate.
# A PR for an issue in a milestone targets milestone-<M>. There, anything that would need the owner
# is recorded as a flag for the milestone review instead, because the milestone PR into the trunk waits for them.
#   merge-gate.sh <pr> [--dry-run]
# Exit status: 0 merged (or would merge, or merged already), 1 not ready or a call after the merge failed,
# 2 ready but needs the owner.
set -u
# Stop Git Bash rewriting ref:path arguments into Windows paths.
# The check doesn't get these: it runs with the caller's own values, or none, as it would without the gate.
caller_msys="$(declare -p MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL 2>/dev/null)"
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
PR="${1:?usage: merge-gate.sh <pr> [--dry-run]}"; DRY="${2:-}"
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$(git rev-parse --show-toplevel)" || exit 1
own="skills/work-issue/tools"
# GitHub closes an issue by itself only when its PR merges into the default branch.
default="$(git ls-remote --symref origin HEAD | awk '$1 == "ref:" && $3 == "HEAD" {sub("^refs/heads/", "", $2); print $2}')"
# The trunk, named by the same rules as trunk.sh, but here: the gate runs no trunk.sh, so a changed copy can't
# choose the branch that the gate compares itself with. BASE_BRANCH in .factory/config on the default branch names
# it, or else it's the default branch. test/acceptance/50-gate-and-trunk-sh-agree checks both give the same answer.
notrunk() { echo "GATE: NOT READY"; echo "- can't find the trunk: $1"; exit 1; }
[ -n "$default" ] || notrunk "origin's HEAD isn't readable"
# Every fetch takes --no-tags: with remote.origin.tagOpt=--tags, a fetch also fetches every tag, and fails when
# the clone has a tag at another commit than origin's (#125). The gate reads the lock tags from origin by itself.
git fetch -q --no-tags origin "+refs/heads/$default:refs/remotes/origin/$default" 2>/dev/null || notrunk "can't fetch $default"
trunk="$default"
if dconfig="$(git show "refs/remotes/origin/$default:.factory/config" 2>/dev/null)"; then
  # As the scripts that source the config read it, CRLF line endings included. eval, not source <(...), which reads
  # nothing on macOS's bash 3.2. $'...' puts a real CR in the pattern, because BSD sed reads \r as r.
  set="$(set +u; eval "$(printf '%s\n' "$dconfig" | sed $'s/\r$//')" >/dev/null 2>&1; printf '%s' "${BASE_BRANCH-}")"
  [ -z "$set" ] || trunk="$set"
fi
if [ "$trunk" != "$default" ]; then
  git check-ref-format --branch "$trunk" >/dev/null 2>&1 || notrunk "BASE_BRANCH on $default isn't a branch name: $trunk"
  git ls-remote --exit-code --heads origin "refs/heads/$trunk" >/dev/null 2>&1 \
    || notrunk "BASE_BRANCH on $default names $trunk, but origin has no branch $trunk"
fi
# GitHub only through its REST API (gh api): Claude Code cloud sessions refuse GraphQL.
R="repos/{owner}/{repo}"
q() { gh api "$R/pulls/$PR" --jq "$1"; }
# list <path>: every page of a list, 100 a page.
list() { gh api --paginate "$1?per_page=100" --jq "$2"; }
base="$(q .base.ref)"
git fetch -q --no-tags origin "$trunk" "$base" "+refs/pull/$PR/head:refs/factory/pr-$PR" \
  || { echo "can't fetch PR $PR" >&2; exit 1; }
# In a repo whose trunk holds the gate, only the trunk's copy may judge a PR, so a PR can't change the gate
# that judges it.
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
if git cat-file -e "origin/$trunk:$own/merge-gate.sh" 2>/dev/null; then
  for f in merge-gate.sh trunk.sh; do
    mine="$tools/$f"; [ "$f" = merge-gate.sh ] && mine="$tools/$(basename "${BASH_SOURCE[0]}")"
    if ! same "$mine" "origin/$trunk:$own/$f"; then
      echo "GATE: NOT READY"
      echo "- this gate's $own/$f isn't $trunk's copy: run the gate from a worktree of origin/$trunk"
      exit 1
    fi
  done
fi
config="$(git show "origin/$trunk:.factory/config")" || { echo "no .factory/config on $trunk" >&2; exit 1; }
# eval, not source <(...), which reads nothing on macOS's bash 3.2.
# Only the trunk's config sets these, not the caller's shell.
unset ACCEPTANCE_TESTS DOCS_DIR SPECS_DIR ADRS_DIR SUPPRESSIONS
eval "$config"

branch="$(q .head.ref)"
# GitHub's API can lag just after a push. FACTORY_GATE_RETRY_WAIT sets the seconds between tries, for tests.
for _ in 1 2 3 4 5; do
  head="$(q .head.sha)"
  [ "$(git rev-parse "refs/factory/pr-$PR")" = "$head" ] && break
  sleep "${FACTORY_GATE_RETRY_WAIT:-3}"; git fetch -q --no-tags origin "+refs/pull/$PR/head:refs/factory/pr-$PR"
done
fail=(); human=()
no() { fail+=("$1"); }
ask() { human+=("$1"); }
n=""; [[ "$branch" =~ ^issue-([0-9]+) ]] && n="${BASH_REMATCH[1]}"

# suppressions <file>: each line that the PR adds to <file> and that matches SUPPRESSIONS, as
# "<file>:<line number>: <text>; ". A CR at the end of a line doesn't count. -a: a line that isn't valid UTF-8 is
# still text.
suppressions() {
  local added
  added="$(mktemp)" || return
  # One line for each added line: <line number>, a tab, then the text. The text alone goes to grep, so a regex
  # anchored with ^ or $ works as on the line itself. grep -n numbers the added lines; awk turns those into the
  # file's line numbers.
  git --literal-pathspecs diff --no-renames --no-color -U0 "origin/$base...$head" -- "$1" \
    | awk '/^@@ / { split($3, a, ","); n = substr(a[1], 2) + 0; h = 1; next }
           h && /^\+/ { sub(/\r$/, ""); print n "\t" substr($0, 2); n++ }' > "$added"
  cut -f2- "$added" | grep -anE -- "$SUPPRESSIONS" | cut -d: -f1 \
    | awk -F'\t' -v f="$1" 'NR == FNR { hit[$1] = 1; next }
                            hit[FNR] { printf "%s:%s: %s; ", f, $1, substr($0, length($1) + 2) }' - "$added"
  rm -f "$added"
}

# owner_rules: the rules that send a PR to the owner, or into a milestone branch flag it. Reads $labels.
# --no-renames, so a file renamed away counts under its old name too. -z, because git quotes a name with a quote,
# a backslash, a tab or another control character in it, even with core.quotePath off.
# The docs: the specs, the ADRs, the index and the roadmap. Builders don't change them, so the owner looks.
# Suppressions: lines that the PR adds, not removes, that match SUPPRESSIONS, a regex for a line that silences a
# tool. An empty SUPPRESSIONS turns the rule off.
# Markdown outside DOCS_DIR: .md files that the PR adds, so a file it moves counts under its new path. A changed
# file doesn't count, and nor does one that already has a reason as a protected path or one of the docs.
owner_rules() {
  local hit="" docs="" sups="" mds="" f lines
  if [ -n "$n" ]; then
    [ "$base" != "$trunk" ] || [ "$AUTO_MERGE" = on ] || ask "AUTO_MERGE is off"
    grep -qx 'risk:low' <<<"$labels" || ask "issue #$n isn't risk:low"
    grep -qx 'risk:high' <<<"$labels" && ask "issue #$n is risk:high"
  fi
  DOCS_DIR="${DOCS_DIR:-docs}"; SPECS_DIR="${SPECS_DIR:-docs/specs}"; ADRS_DIR="${ADRS_DIR:-docs/adrs}"
  while IFS= read -r -d '' f; do
    ! grep -qE "$PROTECTED" <<<"$f" || hit="$hit$f "
    case "$f" in
      "${SPECS_DIR%/}"/* | "${ADRS_DIR%/}"/* | "${DOCS_DIR%/}/README.md" | "${DOCS_DIR%/}/roadmap.md") docs="$docs$f " ;;
    esac
    [ -z "${SUPPRESSIONS:-}" ] || sups="$sups$(suppressions "$f")"
  done < <(git diff --no-renames --name-only -z "origin/$base...$head")
  [ -z "$hit" ] || ask "touches protected paths: $hit"
  [ -z "$docs" ] || ask "touches the docs: $docs"
  [ -z "$sups" ] || ask "adds suppressions, lines that match SUPPRESSIONS: ${sups%; }"
  while IFS= read -r -d '' f; do
    ! grep -qE "$PROTECTED" <<<"$f" || continue
    case "$f" in "${DOCS_DIR%/}"/* | "${SPECS_DIR%/}"/* | "${ADRS_DIR%/}"/*) ;; *.md) mds="$mds$f " ;; esac
  done < <(git diff --no-renames --diff-filter=A --name-only -z "origin/$base...$head")
  [ -z "$mds" ] || ask "adds Markdown files outside DOCS_DIR ($DOCS_DIR): ${mds% }"
  lines="$(git diff --numstat "origin/$base...$head" | grep -vE "$IGNORE_SIZE" | awk '$1 != "-" {s += $1 + $2} END {print s + 0}')"
  [ "$lines" -le "$MAX_LINES" ] || ask "$lines changed lines is over the $MAX_LINES limit"
}

# finish: the calls after the merge: remove factory:review from the issue, add factory:flagged and post the
# factory-flags: comment when there are flags, and close the issue when the base isn't the default branch, where
# GitHub doesn't close it. Each call that is already done is skipped, so a second run posts no second comment.
# Returns 1, naming each call that failed and the next step, if any failed. Reads $labels and $flags.
finish() {
  local failed=() posted
  if grep -qx 'factory:review' <<<"$labels"; then
    gh api -X DELETE "$R/issues/$n/labels/factory:review" >/dev/null || failed+=("remove factory:review from issue #$n")
  fi
  if [ ${#flags[@]} -gt 0 ]; then
    if ! grep -qx 'factory:flagged' <<<"$labels"; then
      gh api -X POST "$R/issues/$n/labels" -f 'labels[]=factory:flagged' >/dev/null \
        || failed+=("add factory:flagged to issue #$n")
    fi
    if ! posted="$(list "$R/issues/$PR/comments" '.[].body')"; then
      failed+=("read the comments of PR $PR, to post the factory-flags: comment")
    elif ! tr -d '\r' <<<"$posted" | grep -q '^factory-flags:'; then
      gh api -X POST "$R/issues/$PR/comments" -f body="factory-flags: $(printf '%s; ' "${flags[@]}")" >/dev/null \
        || failed+=("post the factory-flags: comment on PR $PR")
    fi
  fi
  if [ "$base" != "$default" ]; then
    gh api -X PATCH "$R/issues/$n" -f state=closed -f state_reason=completed >/dev/null || failed+=("close issue #$n")
  fi
  [ ${#failed[@]} -gt 0 ] || return 0
  echo "GATE: MERGE NOT FINISHED"
  echo "PR $PR is merged into $base, but these calls after the merge failed:"
  printf -- '- %s\n' "${failed[@]}"
  echo "Run the gate on PR $PR again: it makes the calls that are left."
  return 1
}

# A merged PR: make the calls after the merge that are left, and apply no other rule. A run that merged it may
# have stopped, or failed, before it made them all.
if [ "$(q .merged)" = true ]; then
  if [ -n "$n" ]; then
    labels="$(list "$R/issues/$n/labels" '.[].name')" || { echo "can't read the labels of issue #$n" >&2; exit 1; }
    owner_rules
    flags=()
    if [ "$base" != "$trunk" ] && [ ${#human[@]} -gt 0 ]; then flags=("${human[@]}"); fi
    [ ${#flags[@]} -eq 0 ] || { echo "flags for the milestone review:"; printf -- '- %s\n' "${flags[@]}"; }
    if [ "$DRY" != --dry-run ]; then finish || exit 1; fi
  fi
  echo "GATE: ALREADY MERGED"; exit 0
fi

[ "$(q .state)" = open ] || no "PR isn't open"
[ "$(q .draft)" = false ] || no "PR is a draft"
[ "$(git rev-parse "refs/factory/pr-$PR")" = "$head" ] || no "fetched head doesn't match the PR"
git merge-base --is-ancestor "origin/$base" "$head" || no "branch is behind $base: rebase it"

if [ -z "$n" ]; then
  no "branch isn't named issue-<N>-..."
else
  q '.body // ""' | grep -qiE "(closes|fixes|resolves) #$n\b" || no "PR body doesn't close #$n"
  labels="$(list "$R/issues/$n/labels" '.[].name')"
  m="$(gh api "$R/issues/$n" --jq '.milestone.number // empty')"
  want="$trunk"; [ -n "$m" ] && want="milestone-$m"
  [ "$base" = "$want" ] || no "PR targets $base, but issue #$n belongs on $want"

  # Paths come unquoted (core.quotePath=false), as the check names them, even with characters outside ASCII.
  # Locks are tags: acceptance/<N>, then acceptance/<N>.1 and .2 for fixed tests, which the verifier judges.
  # The lock workflow creates them. A branch of the same name isn't a lock.
  # Only a lock tag on origin counts (ADR 0015). Each run fetches origin's lock tags into refs of the gate's own,
  # under $locks, and reads only those, so a tag that the clone made, moved or kept isn't a lock, and the gate
  # moves and deletes none of the clone's tags. $locks is new for each run, and nobody can know its name before
  # the run, so the only refs under it are the ones that this fetch writes. One name for every run isn't safe:
  # git fetch doesn't write to a symbolic ref and --prune doesn't delete one, so a symbolic ref that someone left
  # there would stay, as a lock that origin doesn't have or in place of one that it has. The gate deletes its
  # refs when it exits. The empty --refmap stops a tag refspec in the clone's settings from also writing what
  # this fetches over the clone's tags.
  run="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
  [[ "$run" =~ ^[0-9a-f]{32}$ ]] || { echo "can't name the refs for the lock tags of PR $PR" >&2; exit 1; }
  locks="refs/factory/locks/$run"
  # --no-deref: delete these refs themselves, never a ref that one of them names.
  trap 'git for-each-ref --format="delete %(refname)" "$locks/" | git update-ref --no-deref --stdin' EXIT
  git fetch -q --no-tags --refmap= origin "refs/tags/acceptance/*:$locks/acceptance/*" \
    || { echo "can't fetch the lock tags of PR $PR" >&2; exit 1; }
  # lockref <name>: origin's lock tag of that name, by the full name of the gate's ref for it, or nothing.
  lockref() {
    if git rev-parse -q --verify "$locks/$1^{commit}" >/dev/null 2>&1; then echo "$locks/$1"; fi
  }
  tag="acceptance/$n"; base_lock="$(lockref "$tag")"
  amends="$(git for-each-ref --format='%(refname)' "$locks/$tag.*" \
    | sed "s#^$locks/##" | grep -E "^$tag\.[0-9]+$" | sort -t. -k2 -n)"
  # The newest lock, by name: the amendment with the highest number, or $tag. A verdict must name it (ADR 0016).
  newest="$(tail -n 1 <<<"$amends")"; newest="${newest:-$tag}"
  # A lock tag on origin must lead to a commit, maybe through annotated tags. A tag at a blob or a tree has no
  # tests to compare, and without this rule git would read the locked tests from the clone's index (#126).
  notcommit=""
  for t in $tag $amends; do
    if git rev-parse -q --verify "$locks/$t" >/dev/null && ! git rev-parse -q --verify "$locks/$t^{commit}" >/dev/null 2>&1
    then no "lock tag $t on origin isn't a commit"; notcommit=1
    fi
  done
  if [ -n "$notcommit" ]; then :
  elif [ -z "$base_lock" ]; then
    no "no acceptance tests locked ($tag is missing)"
  else
    refs="$base_lock"; for a in $amends; do refs="$refs $(lockref "$a")"; done
    latest="${refs##* }"
    [ "$(grep -c . <<<"$amends")" -le 2 ] || no "acceptance tests amended more than twice: escalate"
    # The tests come before the code (ADR 0021): the first lock's commit is one commit on top of the base, and it
    # changes only files in ACCEPTANCE_DIR. A rebase keeps this true: the tag stays on the old commit, and that
    # commit's parent is still a commit of the base. The lock workflow has the same rule, and this one also
    # covers a tag that someone made by hand. A shallow clone may lack the history that shows where the parent
    # is, so the gate fetches that history before it refuses.
    on_base() { git merge-base --is-ancestor "$base_lock^" "origin/$base"; }
    # change <commit>: the commit's change against the base: each changed file's mode and blob, before and after.
    change() {
      local from
      from="$(git merge-base "origin/$base" "$1")" || return 1
      git diff --raw --no-renames --no-abbrev -z "$from" "$1"
    }
    # same_change <commit> <commit>: the two commits make the same change, and it isn't empty.
    same_change() {
      local a b r=1
      a="$(mktemp)"; b="$(mktemp)"
      if change "$1" > "$a" && change "$2" > "$b" && [ -s "$a" ] && cmp -s "$a" "$b"; then r=0; fi
      rm -f "$a" "$b"; return "$r"
    }
    if [ -z "$(git -c core.quotePath=false diff --name-only "$base_lock^" "$base_lock" -- "$ACCEPTANCE_DIR")" ]; then
      no "$tag adds no acceptance tests"
    elif ! { on_base || { [ "$(git rev-parse --is-shallow-repository)" = true ] \
                          && git fetch -q --no-tags --unshallow origin "$base" 2>/dev/null && on_base; }; } \
        || ! git diff --quiet "$base_lock^" "$base_lock" -- . ":(exclude,literal)$ACCEPTANCE_DIR"; then
      no "the tests weren't locked before the code: $tag isn't one commit on top of $base that changes only files in $ACCEPTANCE_DIR"
    else
      # The first commit of the branch must be the first lock's commit, or one with the same patch, with each
      # changed file whole, byte for byte (ADR 0021): a lock commit made on the base, beside a branch that has the
      # code first, isn't the first commit. A rebase keeps the first commit's patch. The first commit is the
      # oldest on the line of first parents from the head back to the base, so a merge of the base into the
      # branch doesn't count. Two patches with each changed file whole are the same when each changed file has
      # the same mode and blob before and after, so the gate compares those, which needs no patch-id --verbatim.
      first="$(git rev-list --first-parent "$head" "^origin/$base" | tail -n 1)"
      if [ -z "$first" ] || ! same_change "$first" "$base_lock^{commit}"; then
        no "the first commit of the branch isn't the first lock: ${first:-the branch has none}, not $tag or a commit with its patch"
      fi
    fi
    locked="$(for t in $refs; do git -c core.quotePath=false diff --name-only "$t^" "$t" -- "$ACCEPTANCE_DIR"; done | sort -u)"
    # Compare file contents, not history: rebasing rewrites the tagged commits.
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      [ "$(git rev-parse -q --verify "$latest:$f")" = "$(git rev-parse -q --verify "$head:$f")" ] || no "locked test changed: $f"
    done <<<"$locked"
    while IFS= read -r f; do
      [ -z "$f" ] || grep -qxF "$f" <<<"$locked" || no "changes an acceptance test it doesn't own: $f"
    done <<<"$(git -c core.quotePath=false diff --name-only "origin/$base...$head" -- "$ACCEPTANCE_DIR")"
  fi

  # A verdict counts for the head it names, or for an earlier head with the same patch, with each changed file
  # whole, byte for byte, white space included (ADR 0020): a rebase onto a base that changed none of the PR's
  # files changes the commit but not what the verifier judged. A patch id leaves out the hunks' line numbers, so
  # with 3 lines of context the same line added in another place, between the same 3 lines, has the same id
  # (#131). With each changed file whole, it doesn't, and a rebase onto a change to one of the PR's files needs a
  # fresh verdict. The check below still runs on the new head.
  # patch <commit>: print the id of the commit's patch against the base. Prints nothing and returns 2 if this
  # git's patch-id refuses --verbatim, and returns 1 for a patch with no id, such as an empty one (#125).
  # -U$whole: context enough for each changed file whole, in one hunk. Not INT_MAX: git adds two contexts as ints.
  # --verbatim keeps white space, which --stable leaves out. It needs git 2.39 or later.
  # git patch-id reads a line only up to its first NUL byte, and git diff shows a file as text when its NULs come
  # late. So the id is two ids from git patch-id: one of the patch with byte 1 in place of each NUL, and one with
  # byte 2. Two lines that differ in any byte differ in one of the two. LC_ALL=C: BSD tr stops at bytes that
  # aren't valid in the locale's encoding.
  patch() {
    local from b id ids="" whole=999999999
    from="$(git merge-base "origin/$base" "$1")" || return 1
    for b in '\001' '\002'; do
      id="$(git diff -U"$whole" "$from" "$1" | LC_ALL=C tr '\000' "$b" | git patch-id --verbatim 2>/dev/null)" || return 2
      [ -n "$id" ] || return 1
      ids="$ids ${id%% *}"
    done
    printf '%s\n' "$ids"
  }
  # A verdict line: factory-verdict: <pass|fail|human> <commit> <lock>. $judged is the lock that it names, or
  # nothing for a line of the old form, with no lock. The newest line for the head counts.
  verdicts="$(list "$R/issues/$PR/comments" '.[].body' | tr -d '\r' \
    | grep -E '^factory-verdict: [a-z]+ [0-9a-f]{40}([[:space:]].*)?$')"
  read -r _ verdict _ judged <<<"$(grep -E "^factory-verdict: [a-z]+ $head([[:space:]]|\$)" <<<"$verdicts" | tail -1)"
  if [ -z "$verdict" ] && [ -n "$verdicts" ]; then
    now="$(patch "$head")"; got=$?
    # No id, no carry-over: two patches that git can't name aren't the same patch. Only a git that refuses
    # --verbatim gets the message: an empty patch has no id with any git.
    if [ "$got" = 2 ]; then
      echo "can't compare the patch with earlier ones: a verdict carries over only with git 2.39 or later"
    elif [ -n "$now" ]; then
      # The newest verdict for the same patch carries over, and only if it names the newest lock.
      while read -r _ v sha lock; do
        git cat-file -e "$sha^{commit}" 2>/dev/null || git fetch -q --no-tags origin "$sha" 2>/dev/null || continue
        [ "$(patch "$sha")" = "$now" ] || continue
        [ "$lock" != "$newest" ] || { verdict="$v"; judged="$lock"; echo "verdict carried from $sha: same patch"; }
        break
      done < <(awk '{ l[NR] = $0 } END { for (i = NR; i > 0; i--) print l[i] }' <<<"$verdicts") # tac, which macOS lacks
    fi
  fi
  # A verdict counts only if it names the newest lock on origin: the verifier judged no lock that came after it.
  if [ -z "$verdict" ]; then no "no verdict for $head: run verify-pr"
  elif [ -z "$judged" ]; then no "the verdict names no lock: run verify-pr"
  elif [ "$judged" = "$newest" ]; then
    case "$verdict" in
      pass) ;;
      human) ask "verifier says this needs a person" ;;
      *) no "verifier said: $verdict" ;;
    esac
  elif grep -qxF -- "$judged" <<<"$tag"$'\n'"$amends"; then
    no "the verdict judged $judged, and $newest is newer: run verify-pr"
  else
    no "the verdict judged $judged, which isn't a lock of issue #$n on origin: run verify-pr"
  fi
fi

# CI on the head commit: its runs may cover systems the check below doesn't, such as macOS. A run that failed, or
# ended any way but success, neutral or skipped, refuses the PR, and so does a run still going. No CI passes.
if runs="$(gh api --paginate "$R/commits/$head/check-runs?per_page=100" \
     --jq '.check_runs[] | "\(.status)\u001f\(.conclusion // "")\u001f\(.name)"')"; then
  # A unit separator, not a tab: read collapses tabs, and a run still going has an empty conclusion.
  while IFS=$'\037' read -r st con name; do
    [ -n "$st" ] || continue
    if [ "$st" != completed ]; then no "CI still running: $name"
    else
      case "$con" in success | neutral | skipped) ;; *) no "CI failed: $name ($con)" ;; esac
    fi
  done <<<"$runs"
else
  no "can't read the CI runs of $head"
fi

owner_rules

# Slowest, so last: skip it if the PR already can't pass.
if [ ${#fail[@]} -eq 0 ]; then
  tmp="$(cd "$(mktemp -d)" && { pwd -W 2>/dev/null || pwd; })/pr-$PR"; script="$(mktemp)"
  git show "origin/$trunk:.factory/check.sh" > "$script"
  git worktree add -q --detach "$tmp" "$head"
  # The check writes each test file's result here: a new file outside the checkout, so a file in the PR can't
  # stand in for it. One line per file, "pass <path>" or "fail <path>".
  rdir="$(mktemp -d)"; results="$rdir/results"
  if (unset MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL; eval "$caller_msys"; FACTORY_RESULTS="$results" bash "$script" "$tmp") \
       > "$script.log" 2>&1; then
    echo "check: pass"
    if [ ! -s "$results" ]; then
      no "the check reported no test results: it must write them to FACTORY_RESULTS"
    else
      # Every locked test must have run and passed. ACCEPTANCE_TESTS picks the tests among the locked files.
      # LC_ALL=C: BSD tr and grep stop at bytes that aren't valid in the locale's encoding, and a check may write any.
      LC_ALL=C tr -d '\r' < "$results" > "$rdir/clean"
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        if [ -n "${ACCEPTANCE_TESTS:-}" ]; then
          printf '%s\n' "$f" | grep -qE -- "$ACCEPTANCE_TESTS"; [ $? -eq 1 ] && continue
        fi
        if LC_ALL=C grep -aqxF -- "fail $f" "$rdir/clean"; then no "locked test didn't pass: $f"
        elif ! LC_ALL=C grep -aqxF -- "pass $f" "$rdir/clean"; then no "locked test didn't run: $f"
        fi
      done <<<"${locked:-}"
    fi
  else
    no "check failed on a clean checkout"; tail -12 "$script.log"
  fi
  git worktree remove --force "$tmp"; rm -rf "$script" "$script.log" "$rdir"
fi

if [ ${#fail[@]} -gt 0 ]; then
  echo "GATE: NOT READY"; printf -- '- %s\n' "${fail[@]}"; exit 1
fi
flags=()
if [ "$base" != "$trunk" ] && [ ${#human[@]} -gt 0 ]; then flags=("${human[@]}"); human=(); fi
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
# The sha makes GitHub refuse the merge if the head moved after the checks above.
gh api -X PUT "$R/pulls/$PR/merge" -f merge_method=squash -f sha="$head" >/dev/null || { echo "merge failed" >&2; exit 1; }
gh api -X DELETE "$R/git/refs/heads/$branch" >/dev/null || echo "merged, but couldn't delete branch $branch" >&2
finish || exit 1
echo "GATE: MERGED into $base"
