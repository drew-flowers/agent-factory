#!/usr/bin/env bash
# bench/run.sh --repo <owner/name> --variant <name> [--runs <N>] (<issue>... | --milestone <M>)
# Build closed issues of this repo again in a throwaway repo, with one variant of the factory's rules, and record each
# run in bench/results.jsonl. See ADR 0031. Run it in this repo's clone. It never creates a repo: --repo names one
# that exists, whose history it overwrites.
#   --variant <name>  bench/variants/<name>.variant: rule:, file:, reason: and env: lines, then a patch, which may be
#                     empty. Each env: line is empty or NAME=value.
#   --runs <N>        how many times to build each issue: 3 if not given.
#   <issue>...        the issues to build, in that order. --milestone <M> in their place: each issue of milestone M,
#                     lowest number first.
# Before any run, it finds each issue's base: the first parent of the merge commit of the issue's first merged PR
# from a branch issue-<N>-<slug>. It checks that the variant's patch applies to each base. Then, for each run:
#   1. It makes a milestone K in the throwaway repo, and pushes the base to its trunk and to milestone-<K>, with force.
#      The trunk is this repo's trunk.
#   2. It commits the variant's patch on the base and pushes it to both branches, and sets the variant's env: values
#      for the builder.
#   3. It creates the issue again in the throwaway repo, with its title, body and labels, in milestone K.
#   4. In a clone of the throwaway repo, it runs the builder command, BENCH_BUILDER, with the prompt as its last
#      argument. The prompt is BENCH_PROMPT if it is set and not empty, else "/work-issue <N>", where <N> is the new
#      issue. In BENCH_PROMPT, {number}, {title} and {body} stand for the new issue's.
#   Then it adds a JSON line to bench/results.jsonl: variant, issue, run, gate (the last "GATE:" line of the builder's
#   result, or "none"), fail_verdicts, amendments, escalations and product_lines (counts.sh's row for the new issue
#   in milestone K, or null when counts.sh fails), and tokens and seconds (from the builder's JSON output, or null).
#   A value that isn't a finite number, such as infinity or NaN, is null. Output that fails to parse as JSON, for any
#   reason, such as nesting too deep for the parser, isn't JSON: the gate comes from it as text, and the run's line
#   is written. If python3 can't read the output at all, the line is written as for empty output.
# Settings from the environment:
#   BENCH_BUILDER  the builder command, split on white space: "claude -p --output-format json" if unset or empty.
#   BENCH_PROMPT   the prompt, as above. A variant's env: line can set it, and BENCH_BUILDER.
#   BENCH_REMOTE   the throwaway repo's git URL: https://github.com/<owner/name>.git if unset or empty.
#   exit 0  every run finished, whatever the builder did
#   exit 1  bad arguments, an unknown or malformed variant, a patch that doesn't apply, or an issue with no merged PR
#   exit 2  a call to GitHub or git failed; it names the call
# Needs bash, git, gh and python3.
set -u
usage() {
  echo "usage: bench/run.sh --repo <owner/name> --variant <name> [--runs <N>] (<issue>... | --milestone <M>)" >&2
  exit 1
}
# die <status> <message>: print the message and exit. Call it only in the main shell: inside $( ) or ( ) it ends
# only that subshell, and the script would carry on.
die() { echo "bench/run.sh: $2" >&2; exit "$1"; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COUNTS="$here/../skills/run-milestone/tools/counts.sh"
TRUNK_SH="$here/../skills/work-issue/tools/trunk.sh"

# number <text>: the whole number above 0 that <text> is, without its leading zeros, or nothing.
number() {
  local LC_ALL=C d
  case "$1" in "" | *[!0123456789]*) return ;; esac
  d="${1#"${1%%[!0]*}"}"
  [ -n "$d" ] && [ "${#d}" -le 9 ] && echo "$d"
}
# matches <text> <regex>: whether <text> matches the extended regex, byte by byte.
matches() {
  local LC_ALL=C
  [[ "$1" =~ $2 ]]
}

repo=""; variant=""; runs=3; milestone=""; issues=()
while [ $# -gt 0 ]; do
  case "$1" in
    --repo | --variant | --runs | --milestone)
      [ $# -ge 2 ] || usage
      case "$1" in
        --repo) repo="$2" ;;
        --variant) variant="$2" ;;
        --runs) runs="$(number "$2")"; [ -n "$runs" ] || usage ;;
        --milestone) milestone="$(number "$2")"; [ -n "$milestone" ] || usage ;;
      esac
      shift 2 ;;
    -*) usage ;;
    *) n="$(number "$1")"; [ -n "$n" ] || usage; issues+=("$n"); shift ;;
  esac
done
matches "$repo" '^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?/[A-Za-z0-9._-]+$' || usage
case "${repo#*/}" in . | ..) usage ;; esac
matches "$variant" '^[A-Za-z0-9][A-Za-z0-9_-]*$' || usage
{ [ -n "$milestone" ] && [ ${#issues[@]} = 0 ]; } || { [ -z "$milestone" ] && [ ${#issues[@]} -gt 0 ]; } || usage

top="$(git rev-parse --show-toplevel 2>/dev/null)" || die 1 "run it in this repo's clone"
vfile="$top/bench/variants/$variant.variant"
[ -f "$vfile" ] || die 1 "there is no variant $variant: no file bench/variants/$variant.variant"
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT

# The variant: its env: values, and its patch in $tmp/patch.
env_names=(); env_values=(); keys=0; seen=""
while IFS= read -r line || [ -n "$line" ]; do
  line="${line%$'\r'}"
  case "$line" in
    rule:* | file:* | reason:*) seen="$seen ${line%%:*}" ;;
    env:*)
      kv="${line#env:}"
      kv="${kv#"${kv%%[![:space:]]*}"}"; kv="${kv%"${kv##*[![:space:]]}"}"
      if [ -n "$kv" ]; then
        matches "$kv" '^[A-Za-z_][A-Za-z0-9_]*=' || die 1 "variant $variant: an env: line isn't NAME=value: $line"
        env_names+=("${kv%%=*}"); env_values+=("${kv#*=}")
      fi ;;
    *) break ;;
  esac
  keys=$((keys + 1))
done < "$vfile"
for k in rule file reason; do
  case "$seen " in *" $k "*) ;; *) die 1 "variant $variant has no $k: line" ;; esac
done
tail -n +$((keys + 1)) "$vfile" > "$tmp/patch"
patched=""; [ -z "$(tr -d ' \t\r\n' < "$tmp/patch")" ] || patched=1

R="repos/{owner}/{repo}"
# get <path> <jq> <file>: every page of GET <path> in this repo, through <jq>, into <file>. On failure, it names the
# call and exits 2. It writes a file, not its standard output, so that it runs in the main shell, where die exits.
get() { gh api --paginate "$1" --jq "$2" > "$3" || die 2 "GitHub call failed: GET $1"; }

if [ -n "$milestone" ]; then
  get "$R/issues?milestone=$milestone&state=all&per_page=100" '.[] | select(.pull_request | not) | .number' "$tmp/list"
  while IFS= read -r n; do [ -z "$n" ] || issues+=("$n"); done < <(sort -n -u "$tmp/list")
  [ ${#issues[@]} -gt 0 ] || die 1 "milestone $milestone has no issues"
fi

# Each issue's base, checked against the patch before anything runs.
get "$R/pulls?state=closed&per_page=100" '.[] | select(.merged_at != null) | "\(.number) \(.head.ref) \(.merge_commit_sha)"' \
  "$tmp/pulls"
bases=()
for n in "${issues[@]}"; do
  merge="$(awk -v b="issue-$n-" 'index($2, b) == 1 && length($2) > length(b) {print $1, $3}' "$tmp/pulls" | sort -n | head -n 1)"
  merge="${merge#* }"
  matches "$merge" '^[0-9a-f]{40}$' || die 1 "issue $n has no merged PR from a branch issue-$n-<slug>"
  git -C "$top" cat-file -e "$merge^{commit}" 2>/dev/null || git -C "$top" fetch -q origin "$merge" \
    || die 2 "git fetch origin $merge failed: the merge commit of issue $n's PR"
  base="$(git -C "$top" rev-parse -q --verify "$merge^1^{commit}")" || die 1 "the merge commit of issue $n's PR, $merge, has no parent"
  if [ -n "$patched" ]; then
    rm -f "$tmp/index"
    { GIT_INDEX_FILE="$tmp/index" git -C "$top" read-tree "$base" \
      && GIT_INDEX_FILE="$tmp/index" git -C "$top" apply --cached --check "$tmp/patch"; } > "$tmp/apply.log" 2>&1 \
      || { cat "$tmp/apply.log" >&2; die 1 "the patch of variant $variant doesn't apply to the base of issue $n, $base"; }
  fi
  bases+=("$base")
done

trunk="$(cd "$top" && bash "$TRUNK_SH")" || die 2 "can't find this repo's trunk"
remote="${BENCH_REMOTE:-https://github.com/$repo.git}"
results="$top/bench/results.jsonl"
mkdir -p "$top/bench" || die 2 "can't make $top/bench"

# py <mode> <args...>: the JSON work, in python3. Modes:
#   issue <issue.json> <milestone>   the request that creates the issue again
#   prompt <template> <number> <issue.json>   the prompt, with {number}, {title} and {body} filled in
#   result <variant> <issue> <run> <builder output> <counts>   the results line; <counts> holds
#                                    "<fail verdicts> <amendments> <escalations> <product lines>", or nothing
PY='
import json, math, re, sys
mode, a = sys.argv[1], sys.argv[2:]
def num(x):
    # x if it is a finite number that a float can hold; None for a bool, infinity, NaN or an int too big for a float.
    if not isinstance(x, (int, float)) or isinstance(x, bool):
        return None
    try:
        return x if math.isfinite(x) else None
    except OverflowError:
        return None
def load(p):
    with open(p, encoding="utf-8", errors="replace") as f:
        return f.read()
def parse(text):
    # The JSON value that text is, or None when it isn'"'"'t JSON. Text that fails to parse for any reason isn'"'"'t JSON:
    # the parser fails in more ways than one kind of exception names, such as RecursionError for deep nesting.
    try:
        return json.loads(text)
    except Exception:
        return None
if mode == "issue":
    i = json.loads(load(a[0]))
    print(json.dumps({"title": i.get("title") or "", "body": i.get("body") or "",
                      "labels": [l["name"] for l in i.get("labels") or []], "milestone": int(a[1])}))
elif mode == "prompt":
    i = json.loads(load(a[2]))
    v = {"number": a[1], "title": i.get("title") or "", "body": i.get("body") or ""}
    sys.stdout.write(re.sub(r"\{(number|title|body)\}", lambda m: v[m.group(1)], a[0]))
elif mode == "result":
    raw = load(a[3])
    out = parse(raw)
    if not isinstance(out, dict):
        out = None
    text = out.get("result") if out and isinstance(out.get("result"), str) else raw
    # A JSON string can hold a lone surrogate, such as from "\ud800", which other JSON readers refuse: make it "?".
    text = text.encode("utf-8", "replace").decode("utf-8")
    gates = [l.rstrip() for l in text.splitlines() if l.startswith("GATE:")]
    tokens = seconds = None
    if out:
        u = out.get("usage") if isinstance(out.get("usage"), dict) else {}
        parts = [num(u.get(k)) for k in ("input_tokens", "output_tokens", "cache_creation_input_tokens",
                                         "cache_read_input_tokens")]
        if any(p is not None for p in parts):
            tokens = num(sum(p or 0 for p in parts))
        ms = num(out.get("duration_ms"))
        if ms is not None:
            seconds = ms / 1000
            seconds = int(seconds) if seconds == int(seconds) else seconds
    # counts.sh prints whole numbers: any other cell is null.
    counts = [int(c) if re.fullmatch(r"[0-9]{1,15}", c) else None for c in load(a[4]).split()]
    counts = counts if len(counts) == 4 else [None] * 4
    print(json.dumps({"variant": a[0], "issue": int(a[1]), "run": int(a[2]),
                      "gate": gates[-1] if gates else "none",
                      "fail_verdicts": counts[0], "amendments": counts[1], "escalations": counts[2],
                      "product_lines": counts[3], "tokens": tokens, "seconds": seconds}, allow_nan=False))
'
py() { python3 -c "$PY" "$@"; }

# counts <dir> <milestone> <issue>: counts.sh's "<fail verdicts> <amendments> <escalations> <product lines>" for the
# issue, run in the clone <dir> of the throwaway repo. Nothing when counts.sh fails.
counts() {
  local out
  out="$(cd "$1" && GH_REPO="$repo" bash "$COUNTS" "$2" 2> "$tmp/counts.err")" \
    || { echo "bench/run.sh: counts.sh $2 failed in the throwaway repo: $(cat "$tmp/counts.err")" >&2; return; }
  awk -v row="#$3" '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    !/^\|/ { next }
    { k = split($0, f, "|") }
    !hdr { hdr = 1; for (i = 2; i < k; i++) h[tolower(trim(f[i]))] = i; next }
    trim(f[2]) == row {
      print trim(f[h["fail verdicts"]]), trim(f[h["amendments"]]), trim(f[h["escalations"]]), trim(f[h["product lines"]])
      exit
    }' <<<"$out"
}

builder_default="claude -p --output-format json"
i=0
for n in "${issues[@]}"; do
  base="${bases[$i]}"; i=$((i + 1))
  gh api "$R/issues/$n" > "$tmp/issue.json" || die 2 "GitHub call failed: GET $R/issues/$n"
  r=0
  while [ "$r" -lt "$runs" ]; do
    r=$((r + 1))
    echo "== $variant: issue $n, run $r of $runs"
    stamp="$(date -u +%Y%m%dT%H%M%SZ)"
    k="$(gh api "repos/$repo/milestones" -f title="bench $variant #$n run $r $stamp-$$" --jq .number)" \
      || die 2 "GitHub call failed: POST repos/$repo/milestones"
    # 1. The base, on the trunk and the milestone branch.
    d="$tmp/run"
    rm -rf "$d"
    git clone -q --shared --no-checkout "$top" "$d" && git -C "$d" checkout -q --detach "$base" \
      && git -C "$d" remote set-url origin "$remote" || die 2 "can't make a clone at $base"
    refs=("HEAD:refs/heads/$trunk" "HEAD:refs/heads/milestone-$k")
    git -C "$d" push -q --force origin "${refs[@]}" || die 2 "git push to $remote failed"
    # 2. The variant's patch.
    if [ -n "$patched" ]; then
      git -C "$d" apply --index "$tmp/patch" \
        && git -C "$d" -c user.name=bench -c user.email=bench@invalid commit -q -m "Bench variant $variant" \
        || die 2 "can't commit the patch of variant $variant on $base"
      git -C "$d" push -q --force origin "${refs[@]}" || die 2 "git push to $remote failed"
    fi
    git -C "$d" fetch -q origin && git -C "$d" checkout -q -B "$trunk" "origin/$trunk" \
      || die 2 "git fetch from $remote failed"
    # 3. The issue, again.
    py issue "$tmp/issue.json" "$k" > "$tmp/request.json" || die 2 "can't read issue $n"
    new="$(gh api "repos/$repo/issues" --input "$tmp/request.json" --jq .number)" \
      || die 2 "GitHub call failed: POST repos/$repo/issues"
    # 4. The builder, with the variant's env: values.
    : > "$tmp/builder.out"
    (
      cd "$d" || exit 2
      j=0
      while [ "$j" -lt ${#env_names[@]} ]; do export "${env_names[$j]}=${env_values[$j]}"; j=$((j + 1)); done
      prompt="/work-issue $new"
      if [ -n "${BENCH_PROMPT:-}" ]; then
        prompt="$(py prompt "$BENCH_PROMPT" "$new" "$tmp/issue.json" && printf x)" || exit 2
        prompt="${prompt%x}"
      fi
      read -r -a cmd <<<"${BENCH_BUILDER:-$builder_default}"
      [ ${#cmd[@]} -gt 0 ] || read -r -a cmd <<<"$builder_default"
      "${cmd[@]}" "$prompt" < /dev/null > "$tmp/builder.out"
    ) || echo "bench/run.sh: the builder exited $? for issue $n, run $r" >&2
    counts "$d" "$k" "$new" > "$tmp/counts"
    # If python3 can't read the builder's output at all, such as when it crashes on it, the line is written as for
    # empty output, and the next runs go on.
    py result "$variant" "$n" "$r" "$tmp/builder.out" "$tmp/counts" > "$tmp/line" 2> "$tmp/line.err" || {
      echo "bench/run.sh: can't read the builder's output for issue $n, run $r: $(tail -n 1 "$tmp/line.err")" >&2
      py result "$variant" "$n" "$r" /dev/null "$tmp/counts" > "$tmp/line"
    } || die 2 "can't write the line of issue $n, run $r"
    cat "$tmp/line" >> "$results" || die 2 "can't write $results"
  done
done
