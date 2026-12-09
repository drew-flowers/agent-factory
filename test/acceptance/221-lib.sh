# shellcheck shell=bash
# For the #221 tests: closed issues of this repo that were built once, on the fake GitHub, a throwaway repo to
# build them again in, a fake builder, and bench/run.sh run on them. Source test/lib/factory.sh first.
#
# $WORK plays this repo's clone. Its main branch starts with rules.txt, which the test variant "t" changes.
# $TARGET plays the throwaway repo's copy on GitHub. bench/run.sh pushes to the git URL in BENCH_REMOTE, which the
# tests point at $TARGET, and it calls GitHub for the repo that --repo names, here o/bench. The fake gh keeps one
# state for every repo, so the tests tell the repos apart by the paths in its log.
BENCH="$ROOT/bench/run.sh"
TARGET="$FX/target.git"
CALLS="$FX/calls"
RESULTS="$WORK/bench/results.jsonl"
export BENCH_REMOTE="$TARGET" BENCH_BUILDER="$FX/builder" B_CALLS="$CALLS"
fx_repo main
git init -q --bare -b main "$TARGET" || fail "git init target"
mkdir -p "$CALLS" "$WORK/bench/variants"
printf 'rule one\nrule two\nrule end\n' > "$WORK/rules.txt"
fx_commit main "Add the rules"
g switch -q -C main origin/main

# b_built <issue> <pr> <milestone or null> [body]: issue <issue> is closed, with that body, the labels risk:low and
# factory:flagged, and that milestone. PR <pr>, from branch issue-<issue>-x, was merged into main as a squash: a new
# commit on main, whose first parent is the issue's base. The base's SHA goes to $FX/base-<issue>.
b_built() {
  local n="$1" pr="$2" ms="$3" body="${4:-The body of issue $1.}" base merge
  g fetch -q origin
  g switch -q -C main origin/main
  base="$(git -C "$WORK" rev-parse HEAD)"
  echo "$base" > "$FX/base-$n"
  echo "built $n" > "$WORK/built-$n.txt"
  fx_commit main "Build #$n"
  merge="$(git -C "$ORIGIN" rev-parse main)"
  g switch -q -C main origin/main
  fx_state --arg n "$n" --arg pr "$pr" --argjson m "$ms" --arg b "$body" --arg sha "$merge" '
    .issues[$n] = {number: ($n | tonumber), title: "Issue \($n)", body: $b, state: "closed", state_reason: "completed",
      labels: [{name: "risk:low"}, {name: "factory:flagged"}],
      milestone: (if $m == null then null else {number: $m, title: "Milestone \($m)"} end)}
    | .pulls[$pr] = {number: ($pr | tonumber), state: "closed", draft: false, merged: true,
      merged_at: "2026-01-02T03:04:05Z", merge_commit_sha: $sha, body: "Closes #\($n)",
      head: {ref: "issue-\($n)-x", sha: $sha}, base: {ref: "main"}}'
}

# b_variant <name> <file text>: write bench/variants/<name>.variant in the clone, with exactly that text.
b_variant() { printf '%s' "$2" > "$WORK/bench/variants/$1.variant"; }

# B_PATCH: a patch that removes "rule two" from rules.txt.
B_PATCH='diff --git a/rules.txt b/rules.txt
--- a/rules.txt
+++ b/rules.txt
@@ -1,3 +1,2 @@
 rule one
-rule two
 rule end
'

# b_variant_t: the test variant "t": it removes "rule two" and sets FACTORY_PARALLEL=3 and B_OTHER=a b.
b_variant_t() {
  b_variant t "rule: rule two
file: rules.txt
reason: no recorded reason
env: FACTORY_PARALLEL=3
env: B_OTHER=a b
$B_PATCH"
}

# The fake builder. For each call it makes a folder $CALLS/<k>, k from 1, and records there: its arguments, one a
# line (args), the folder it runs in (pwd), the commit it runs on (head) and that commit's parent (parent), its
# rules.txt (rules), its FACTORY_PARALLEL and B_OTHER (env), its origin (origin), and GitHub's issues as the fake gh
# holds them when it starts (issues.json). If $FX/builder-act exists, it runs it with the call's last argument
# first. It prints $FX/builder-out if that exists, else $FX/builder-default-out: B_OUT.
printf '%s\n' '{"type":"result","subtype":"success","is_error":false,"result":"Built it.\nGATE: NOT READY\n- a reason\nGATE: MERGED into milestone-1\nLAND: MERGED","duration_ms":61500,"num_turns":3,"total_cost_usd":0.5,"usage":{"input_tokens":100,"output_tokens":20,"cache_creation_input_tokens":3,"cache_read_input_tokens":1000}}' \
  > "$FX/builder-default-out"
cat > "$FX/builder" <<'EOF'
#!/usr/bin/env bash
k=1; while [ -e "$B_CALLS/$k" ]; do k=$((k + 1)); done
d="$B_CALLS/$k"; mkdir -p "$d"
printf '%s\n' "$@" > "$d/args"
pwd > "$d/pwd"
git rev-parse HEAD > "$d/head" 2>/dev/null
git rev-parse HEAD^ > "$d/parent" 2>/dev/null
cat rules.txt > "$d/rules" 2>/dev/null
printf 'FACTORY_PARALLEL=%s\nB_OTHER=%s\n' "${FACTORY_PARALLEL-unset}" "${B_OTHER-unset}" > "$d/env"
git remote get-url origin > "$d/origin" 2>/dev/null
jq '.issues' "$FAKE_GH_STATE" > "$d/issues.json"
for last in "$@"; do :; done
if [ -e "$B_FX/builder-act" ]; then bash "$B_FX/builder-act" "$last" >> "$d/act.log" 2>&1; fi
if [ -e "$B_FX/builder-out" ]; then cat "$B_FX/builder-out"; else cat "$B_FX/builder-default-out"; fi
EOF
chmod +x "$FX/builder"
export B_FX="$FX"

# run_bench [args...]: run bench/run.sh in the clone. Sets STATUS; standard output and error are in $OUT.
run_bench() {
  STATUS=0
  (cd "$WORK" && bash "$BENCH" "$@") < /dev/null > "$OUT" 2>&1 || STATUS=$?
  : "$STATUS" # expect_status, in test/lib/factory.sh, reads it.
}

# calls: how many times the builder ran.
calls() { find "$CALLS" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' '; }

# call_file <k> <name>: a file that builder call <k> recorded.
call_file() { cat "$CALLS/$1/$2"; }

# results: the lines of bench/results.jsonl, or nothing when it doesn't exist.
results() { [ ! -e "$RESULTS" ] || cat "$RESULTS"; }

# posts: how many calls changed GitHub: any call but a GET, from the fake gh's log.
posts() { jq -s '[.[] | select(.method != "GET")] | length' "$FAKE_GH_LOG"; }

# no_repo_created: no call made a repo: a POST to user/repos or orgs/<org>/repos.
no_repo_created() {
  [ "$(jq -s '[.[] | select(.method == "POST" and (.path | test("(^|/)(user|orgs/[^/]+)/repos/?$")))] | length' \
    "$FAKE_GH_LOG")" = 0 ] || fail "bench/run.sh created a repo"
}

# target_heads: the branches on the throwaway repo, with their commits.
target_heads() { git -C "$TARGET" for-each-ref --format='%(refname) %(objectname)' refs/heads; }

# expect_nothing_ran: the builder never ran, nothing changed GitHub, nothing reached the throwaway repo, and there
# are no results.
expect_nothing_ran() {
  [ "$(calls)" = 0 ] || fail "the builder ran $(calls) times"
  [ "$(posts)" = 0 ] || fail "bench/run.sh changed GitHub: $(jq -sc '[.[] | select(.method != "GET")]' "$FAKE_GH_LOG")"
  [ -z "$(target_heads)" ] || fail "bench/run.sh pushed to the throwaway repo: $(target_heads)"
  [ -z "$(results)" ] || fail "bench/run.sh wrote results: $(results)"
}
