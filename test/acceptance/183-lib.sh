# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the #183 tests: issues, PRs, verdicts and tags of a milestone on the fake GitHub, and counts.sh run on them.
# Source test/lib/factory.sh first.
COUNTS="$ROOT/skills/run-milestone/tools/counts.sh"
SHA=0123456789abcdef0123456789abcdef01234567
fx_repo main

# m_issue <issue> <milestone>: an open issue in milestone <milestone>, or in none when it's null.
m_issue() {
  fx_state --arg n "$1" --argjson m "$2" '.issues[$n] = {number: ($n | tonumber), title: "Issue \($n)", body: "",
    state: "open", state_reason: null, labels: [],
    milestone: (if $m == null then null else {number: $m, title: "Causes \($m)"} end)}'
}

# m_pr <pr> <head ref> [state]: PR <pr> from branch <head ref> into milestone-8. state is open (the default) or
# closed.
m_pr() {
  fx_state --arg pr "$1" --arg ref "$2" --arg st "${3:-open}" --arg sha "$SHA" '.pulls[$pr] = {number: ($pr | tonumber),
    state: $st, draft: false, merged: false, body: "", head: {ref: $ref, sha: $sha}, base: {ref: "milestone-8"}}'
}

# m_url <issue or PR> <comment id>: the html_url of the comment that m_comment adds.
m_url() { echo "https://github.com/o/r/pull/$1#issuecomment-$2"; }

# m_comment <issue or PR> <comment id> <body>: add a comment, as GitHub lists it, after the others.
m_comment() {
  fx_state --arg n "$1" --argjson id "$2" --arg b "$3" --arg url "$(m_url "$1" "$2")" \
    '.comments[$n] = ((.comments[$n] // []) + [{id: $id, body: $b, user: {login: "verifier"}, html_url: $url}])'
}

# m_fail <pr> <comment id> [cause...]: a fail verdict on <pr>: a finding, one "factory-cause: <cause>" line for each
# cause, then the verdict line.
m_fail() {
  local pr="$1" id="$2" body="Criterion 1 isn't met: the table has no totals." c
  shift 2
  for c in "$@"; do body="$body
factory-cause: $c"; done
  m_comment "$pr" "$id" "$body
factory-verdict: fail $SHA acceptance/1"
}

# m_tag <tag> [annotated]: a tag on origin, at main. With a second argument, an annotated tag.
m_tag() {
  if [ -n "${2:-}" ]; then
    git -C "$ORIGIN" tag -a -m "$1" "$1" main >/dev/null 2>&1 || fail "git tag -a $1"
  else
    git -C "$ORIGIN" tag "$1" main >/dev/null 2>&1 || fail "git tag $1"
  fi
}

# run_counts [args...]: run counts.sh in the clone. Sets STATUS. Its standard output is in $OUT, and its standard
# error in $OUT.err.
run_counts() {
  STATUS=0
  (cd "$WORK" && bash "$COUNTS" "$@") > "$OUT" 2> "$OUT.err" || STATUS=$?
}

# cell <row> <column>: a cell of the table in the output's "## Counts" section. <row> is the row's first cell, such
# as "#12" or "total"; <column> is an extended regex that the column's heading matches. Both ignore case, and
# backticks and asterisks around a cell. Prints nothing when there is no such cell.
cell() {
  awk -v row="$1" -v col="$2" '
    function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
    { sub(/\r$/, "") }
    /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    !ins || !/^\|/ { next }
    { n = split($0, f, "|") }
    !hdr { hdr = 1; for (i = 2; i < n; i++) h[i] = tolower(trim(f[i])); next }
    trim(f[2]) ~ /^:?-+:?$/ { next }
    tolower(trim(f[2])) == tolower(row) {
      for (i = 2; i < n; i++) if (h[i] ~ tolower(col)) { print trim(f[i]); exit }
    }
  ' "$OUT"
}

# expect_row <row> <fail verdicts> <amendments> <escalations> <criterion> <test> <check> <code> <tooling> <other>
expect_row() {
  local row="$1" got i=0 c
  local w='([^a-z]|$)' b='(^|[^a-z])'
  local cols=(fail amend escalat "${b}criterion$w" "${b}test$w" "${b}check$w" "${b}code$w" "${b}tooling$w" "${b}other$w")
  shift
  for c in "${cols[@]}"; do
    i=$((i + 1))
    got="$(cell "$row" "$c")"
    [ "$got" = "${!i}" ] || fail "row $row, column /$c/: expected ${!i}, got '$got'"
  done
}

# posts_to_issues: how many issues the script created: POST calls to the issues list, from the fake gh's log.
posts_to_issues() {
  jq -s '[.[] | select(.method == "POST" and (.path | test("/issues/?$")))] | length' "$FAKE_GH_LOG"
}
