# shellcheck shell=bash
# For the tests of the gate's owner rules and their settings (#30, #92, #175, #176, #178, #228, #241, #243): one
# fixture for a rule, which holds a commit of the trunk, main, for each setting a case needs, and the PR's commits
# on top of it. Each case puts one of them on origin as main, milestone-2, the lock tag and PR <GC_PR>'s head, so a
# case costs a restore and a few calls, not a new repo. Source test/lib/factory.sh first.
# The fixture names its commits refs/gc/<name>, in the clone and on origin.
# GC_N and GC_PR: the issue and the PR of every case, 5 and 9 unless the test sets them before it calls gc_pr.
GC_N="${GC_N:-5}"; GC_PR="${GC_PR:-9}"

# gc_repo [AUTO_MERGE]: fx_repo main <AUTO_MERGE>, with the clone detached at main, whose commit is named start.
gc_repo() {
  fx_repo main "${1:-off}"
  g switch -q --detach main
  g update-ref refs/gc/start HEAD
}

# gc_at <name>: detach the clone at the commit named <name>, to build on it.
gc_at() { g switch -q --detach "refs/gc/$1"; }

# gc_name <name>: commit every change in the clone, with <name> as the message, and name HEAD <name>. With no
# change, <name> is the commit that HEAD already is.
gc_name() {
  g add -A
  git -C "$WORK" diff --cached --quiet || g commit -q -m "$1"
  g update-ref "refs/gc/$1" HEAD
}

# gc_set <key> <value>: set a setting in the clone's .factory/config, replacing any line for it, as fx_set does.
gc_set() {
  local f="$WORK/.factory/config"
  grep -v "^$1=" "$f" > "$f.tmp"; mv "$f.tmp" "$f"
  printf '%s=%s\n' "$1" "$2" >> "$f"
}

# gc_drop <regex>: remove each line of the clone's .factory/config that the extended regex <regex> matches.
gc_drop() {
  local f="$WORK/.factory/config"
  grep -vE -- "$1" "$f" > "$f.tmp"; mv "$f.tmp" "$f"
}

# gc_lock <main>: on the commit named <main>, the two commits of fx_pr for issue GC_N: the locked acceptance test,
# named <main>-lock, then the implementation, named <main>-impl. The clone stays at <main>-impl.
gc_lock() {
  gc_at "$1"
  fx_write_test "$GC_N" 'exit 0'
  g add -A; g commit -q -m "Add acceptance tests for #$GC_N"; g update-ref "refs/gc/$1-lock" HEAD
  echo "change for #$GC_N" > "$WORK/change-$GC_N.txt"
  g add -A; g commit -q -m "Implement #$GC_N"; g update-ref "refs/gc/$1-impl" HEAD
}

# gc_file <path> <text>: set <path> in the clone to <text> and a newline, as fx_pr_change does.
gc_file() {
  mkdir -p "$(dirname "$WORK/$1")"
  printf '%s\n' "$2" > "$WORK/$1"
}

# gc_save: push every named commit to origin and save the fixture as gc.
gc_save() {
  g push -q origin 'refs/gc/*:refs/gc/*'
  fx_save gc
}

# gc_pr <main> <lock> <head> [base]: restore the fixture, then put the commit named <main> on origin as main and
# milestone-2, and open PR GC_PR, whose head is the commit named <head>, into <base>, main unless given. The lock
# tag acceptance/<GC_N> is the commit named <lock>. Issue GC_N is risk:low and factory:review, and into
# milestone-2 it is in milestone 2. The PR has a pass verdict for its head that names the lock.
# A <lock> of "-" means no lock tag: issue GC_N also has factory:no-lock, and the verdict names none, as for the
# PR of #228's issue with no lock. Sets HEAD_SHA and BRANCH.
gc_pr() {
  local main="$1" lock="$2" head="$3" base="${4:-main}" name=acceptance/$GC_N
  fx_restore gc
  BRANCH="issue-$GC_N-change"
  HEAD_SHA="$(git -C "$ORIGIN" rev-parse --verify -q "refs/gc/$head")" || fail "no commit named $head"
  [ "$lock" != - ] || name=none
  {
    printf 'update refs/heads/main refs/gc/%s\nupdate refs/heads/milestone-2 refs/gc/%s\n' "$main" "$main"
    printf 'update refs/heads/%s refs/gc/%s\nupdate refs/pull/%s/head refs/gc/%s\n' "$BRANCH" "$head" "$GC_PR" "$head"
    [ "$lock" = - ] || printf 'update refs/tags/acceptance/%s refs/gc/%s\n' "$GC_N" "$lock"
  } | git -C "$ORIGIN" update-ref --stdin || fail "update-ref for the case $main $lock $head"
  fx_state --arg n "$GC_N" --arg pr "$GC_PR" --arg base "$base" --arg br "$BRANCH" --arg sha "$HEAD_SHA" \
    --arg lock "$name" '
    .pulls[$pr] = {number: ($pr|tonumber), state: "open", draft: false, merged: false,
                   body: "Closes #\($n)", head: {ref: $br, sha: $sha}, base: {ref: $base}}
    | .issues[$n] = {number: ($n|tonumber), state: "open", state_reason: null,
                     labels: ([{name: "risk:low"}, {name: "factory:review"}]
                              + if $lock == "none" then [{name: "factory:no-lock"}] else [] end),
                     milestone: (if $base == "main" then null else {number: 2, title: "Two"} end)}
    | .comments[$pr] = [{id: 1, body: "factory-verdict: pass \($sha) \($lock)"}]'
}

# gc_labels <name>...: issue GC_N's labels are these, in place of the ones gc_pr gave it.
gc_labels() {
  local names
  names="$(jq -n '$ARGS.positional | map({name: .})' --args "$@")" || fail "jq: labels"
  fx_state --arg n "$GC_N" --argjson l "$names" '.issues[$n].labels = $l'
}
