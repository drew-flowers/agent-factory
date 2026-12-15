#!/usr/bin/env bash
# pick-batch.sh <milestone>: print what a run of run-milestone does with each open issue of the milestone: one line
# for each, in order of issue number. The first of these rules that fits an issue gives its line:
#   wait <N>                   it waits for the owner: it has factory:needs-human, and decision.sh <N> exits 1
#   wait <N> depends on #<K>   <K>, an issue that it depends on, waits for the owner; the lowest such <K>
#   approval <N> <PR> <state>  it has a decision, and an approval PR: a PR from decision-<N>-<E> into milestone-<M>,
#                              the newest one. <state> is open, closed (closed with no merge) or merged
#   decided <N> <E>            it has a decision, and no approval PR: it has factory:needs-human, and decision.sh <N>
#                              exits 0. <E> is the id of the issue's newest comment that starts with
#                              "factory-escalation:"
#   batch <N> resume           it has factory:in-progress or factory:review
#   batch <N> ready            it is in the batch
#   skip <N> <reason>          any other open issue, with the reason
# An issue depends on each issue that its body's "## Depends on" section names as #<number>.
# The batch is empty when an issue is resumed. Otherwise it takes factory:ready issues whose dependencies are all
# closed: type:bug first, then the lowest number, up to <P>. An issue is added only while none of its Touches overlaps
# a Touches entry of an issue in the batch. The Touches of an issue are the entries in backticks in its body's
# "## Touches" section. An issue with none is in a batch only as the first issue, and then alone. Two entries overlap
# when the part of one before its first "*", "?" or "[" is a prefix of the other's part before its first "*", "?" or
# "[". A section ends at the next heading of level 1 or 2, and lines in a fenced code block don't count.
# <P> is FACTORY_PARALLEL when it is a whole number of 1 or more, else PARALLEL in .factory/config in the current
# directory when it is one, else 1. A value it ignores, it names on standard error with the value it used.
#   exit 0  it printed the lines
#   exit 1  bad arguments; it prints its usage
#   exit 2  a call to GitHub failed; it names the call, and prints no line
# Run it in the repo's clone. Runs on macOS's bash 3.2.
set -u
M="${1:-}"
[ $# = 1 ] && [[ "$M" =~ ^[1-9][0-9]*$ ]] || { echo "usage: pick-batch.sh <milestone number>" >&2; exit 1; }
R="repos/{owner}/{repo}"
DECISION="$(cd "$(dirname "$0")/../../work-issue/tools" && pwd)/decision.sh"

# whole <value>: the value is a whole number of 1 or more.
whole() { [[ "$1" =~ ^[0-9]+$ ]] && [[ "$1" =~ [1-9] ]]; }

config=""
if [ -f .factory/config ]; then
  config="$(sed -n 's/^PARALLEL=//p' .factory/config | tail -n 1 | tr -d '\r')"
  config="${config#[\"\']}"; config="${config%[\"\']}"
fi
P=""
bad_env=""
bad_config=""
if [ -n "${FACTORY_PARALLEL+set}" ]; then
  if whole "$FACTORY_PARALLEL"; then P="$FACTORY_PARALLEL"; else bad_env=1; fi
fi
if [ -z "$P" ] && [ -n "$config" ]; then
  if whole "$config"; then P="$config"; else bad_config=1; fi
fi
P="${P:-1}"
# ignored <setting>: name on standard error a setting that isn't a whole number of 1 or more, and <P>.
ignored() { printf "pick-batch.sh: ignored %s, which isn't a whole number of 1 or more, and used <P> = %s\n" "$1" "$P" >&2; }
[ -z "$bad_env" ] || ignored "FACTORY_PARALLEL='$FACTORY_PARALLEL'"
[ -z "$bad_config" ] || ignored "PARALLEL='$config' in .factory/config"

# get <path> <jq>: every page of GET <path>, through <jq>. On failure, it names the call, and returns 2.
get() {
  gh api --paginate "$1" --jq "$2" || { echo "pick-batch.sh: GitHub call failed: GET $1" >&2; return 2; }
}

# The facts of each open issue of the milestone, tab-separated:
#   I <N> <needs-human> <resume> <ready> <bug> <Touches entries>   each flag 1 or 0
#   D <N> <K>                                                      for each issue <K> that <N> depends on
#   T <N> <prefix>                                                 for each Touches entry: its part before *, ? or [
facts="$(get "$R/issues?milestone=$M&state=open&per_page=100" 'def lines: (. // "") | split("\n") | map(sub("\r$"; ""));
  def section($name): reduce lines[] as $l ({in: false, fence: null, out: []};
      ([$l | capture("^ {0,3}(?<f>```|~~~)") | .f] | first) as $f
      | if .fence != null then (if $f == .fence then .fence = null else . end)
        elif $f != null then .fence = $f
        elif ($l | test("^ {0,3}#{1,2}([ \t]|$)")) then .in = ($l | test("^ {0,3}##[ \t]+" + $name + "[ \t#]*$"; "i"))
        elif .in then .out += [$l]
        else . end)
    | .out;
  def flag($names): if any(.[]; . as $x | $names | index([$x]) != null) then 1 else 0 end;
  .[] | select(.pull_request | not) | .number as $n | [.labels[].name] as $l
  | [.body | section("touches")[] | scan("`([^`]+)`") | .[0] | gsub("[\t\r\n]"; " ") | sub("[*?\\[].*$"; "")] as $t
  | ([.body | section("depends on")[] | scan("#([0-9]+)") | .[0] | tonumber] | unique) as $d
  | "I\t\($n)\t\($l | flag(["factory:needs-human"]))\t\($l | flag(["factory:in-progress", "factory:review"]))\t\($l | flag(["factory:ready"]))\t\($l | flag(["type:bug"]))\t\($t | length)",
    ($d[] | "D\t\($n)\t\(.)"),
    ($t[] | "T\t\($n)\t\(.)")')" || exit 2

# status <N>: print "wait" or "decided" for an issue with factory:needs-human, from decision.sh. Returns 2 when it
# fails.
status() {
  local s=0
  bash "$DECISION" "$1" > /dev/null || s=$?
  case "$s" in
    0) echo decided ;;
    1) echo wait ;;
    *) echo "pick-batch.sh: decision.sh $1 failed: it couldn't read the comments on #$1, or an author's permission" >&2
       return 2 ;;
  esac
}

open_issues="$(awk -F '\t' '$1 == "I" {print $2}' <<<"$facts" | sort -n -u)"

# The status of each issue: S <N> wait | decided <E> | approval <PR> <state>, for each open issue with
# factory:needs-human, and X <K> closed | open | wait for each dependency that isn't an open issue of the milestone.
more=""
for n in $(awk -F '\t' '$1 == "I" && $3 == 1 {print $2}' <<<"$facts"); do
  s="$(status "$n")" || exit 2
  if [ "$s" = decided ]; then
    e="$(get "$R/issues/$n/comments?per_page=100" \
      '.[] | select((.body // "") | startswith("factory-escalation:")) | .id')" || exit 2
    e="${e##*$'\n'}"
    pr="$(get "$R/pulls?head={owner}:decision-$n-$e&base=milestone-$M&state=all&per_page=100" \
      '.[] | "\(.number) \(if .merged_at != null then "merged" elif .state == "open" then "open" else "closed" end)"')" \
      || exit 2
    pr="${pr%%$'\n'*}"
    if [ -n "$pr" ]; then s="approval $pr"; else s="decided $e"; fi
  fi
  more="${more}S	$n	$s
"
done
for k in $(awk -F '\t' '$1 == "D" {print $3}' <<<"$facts" | sort -n -u); do
  grep -qxF "$k" <<<"$open_issues" && continue
  st="$(get "$R/issues/$k" '"\(.state) \(if any(.labels[]?; .name == "factory:needs-human") then 1 else 0 end)"')" || exit 2
  case "$st" in
    "open 1") st="$(status "$k")" || exit 2; [ "$st" = wait ] || st=open ;;
    "open "*) st=open ;;
    *) st=closed ;;
  esac
  more="${more}X	$k	$st
"
done

{ printf '%s\n' "$facts"; printf '%s' "$more"; for n in $open_issues; do printf 'O\t%s\n' "$n"; done; } \
  | awk -F '\t' -v P="$P" '
  $1 == "I" { nh[$2] = $3; resume[$2] = $4; ready[$2] = $5; bug[$2] = $6; nt[$2] = $7 }
  $1 == "D" { deps[$2] = deps[$2] " " $3 }
  $1 == "T" { t[$2, ++tn[$2]] = $3 }
  $1 == "S" { st[$2] = $3 }
  $1 == "X" { st[$2] = $3 }
  $1 == "O" { order[++no] = $2 }
  # first_dep(n, want): the lowest issue that n depends on whose status is want: wait, or open. 0 when none.
  function first_dep(n, want,   k, i, d, s) {
    k = split(deps[n], d, " ")
    for (i = 1; i <= k; i++) {
      s = (d[i] in st) ? st[d[i]] : (d[i] in nh) ? "open" : "closed"
      if (s == "wait" && want == "wait") return d[i]
      if (s != "closed" && want == "open") return d[i]
    }
    return 0
  }
  # prefix(p, s): p is a prefix of s. The empty string is a prefix of each string.
  function prefix(p, s) { return substr(s, 1, length(p)) == p }
  function overlap(a, b,   i, j) {
    for (i = 1; i <= tn[a]; i++) for (j = 1; j <= tn[b]; j++)
      if (prefix(t[a, i], t[b, j]) || prefix(t[b, j], t[a, i])) return 1
    return 0
  }
  END {
    for (i = 1; i <= no; i++) {
      n = order[i]
      if (st[n] == "wait") line[n] = "wait " n
      else if ((k = first_dep(n, "wait"))) line[n] = "wait " n " depends on #" k
      else if (st[n] ~ /^approval /) { split(st[n], a, " "); line[n] = "approval " n " " a[2] " " a[3] }
      else if (st[n] ~ /^decided /) { split(st[n], a, " "); line[n] = "decided " n " " a[2] }
      else if (resume[n]) { line[n] = "batch " n " resume"; resumed = 1 }
    }
    for (pass = 1; pass <= 2; pass++) for (i = 1; i <= no; i++) {
      n = order[i]
      if ((n in line) || !ready[n] || resumed || (pass == 1) != (bug[n] == 1)) continue
      if ((k = first_dep(n, "open"))) { line[n] = "skip " n " it depends on #" k ", which is open"; continue }
      if (size == 0) { batch[++size] = n; line[n] = "batch " n " ready"; alone = !nt[n]; continue }
      if (alone) { line[n] = "skip " n " #" batch[1] " has no Touches, so it is built alone"; continue }
      if (!nt[n]) { line[n] = "skip " n " it has no Touches, so it is built only as the first issue of a batch"; continue }
      if (size >= P + 0) { line[n] = "skip " n " the batch is full, with " size " issues"; continue }
      for (j = 1; j <= size; j++) if (overlap(n, batch[j])) break
      if (j <= size) { line[n] = "skip " n " its Touches overlap those of #" batch[j]; continue }
      batch[++size] = n; line[n] = "batch " n " ready"
    }
    for (i = 1; i <= no; i++) {
      n = order[i]
      if (n in line) print line[n]
      else if (ready[n]) print "skip " n " a resume comes first"
      else print "skip " n " it isn'"'"'t labelled factory:ready"
    }
  }'
