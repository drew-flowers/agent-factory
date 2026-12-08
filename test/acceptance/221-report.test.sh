#!/usr/bin/env bash
# #221: Given bench/results.jsonl, when bench/report.sh runs, then it prints a table with one row for each variant. A
# row holds the number of runs, the number whose gate is GATE: MERGED, and the median of each number field.
# The gate prints "GATE: MERGED into <branch>", so that counts as GATE: MERGED; "GATE: MERGE NOT FINISHED" doesn't.
# The median of an even number of values is the mean of the middle two. The table is Markdown, read here by its
# headings.
source "$(dirname "$0")/../lib/factory.sh"
REPORT="$ROOT/bench/report.sh"
fx_repo main
mkdir -p "$WORK/bench"
cat > "$WORK/bench/results.jsonl" <<'EOF'
{"variant":"v0","issue":5,"run":1,"gate":"GATE: MERGED into milestone-1","fail_verdicts":0,"amendments":0,"escalations":0,"product_lines":10,"tokens":100,"seconds":1.5}
{"variant":"touches","issue":5,"run":1,"gate":"none","fail_verdicts":2,"amendments":1,"escalations":1,"product_lines":6,"tokens":20,"seconds":4}
{"variant":"v0","issue":5,"run":2,"gate":"GATE: NEEDS OWNER","fail_verdicts":2,"amendments":0,"escalations":0,"product_lines":30,"tokens":300,"seconds":4}
{"variant":"v0","issue":6,"run":1,"gate":"GATE: MERGED","fail_verdicts":1,"amendments":1,"escalations":0,"product_lines":20,"tokens":200,"seconds":2.5}
{"variant":"touches","issue":5,"run":2,"gate":"GATE: MERGE NOT FINISHED","fail_verdicts":1,"amendments":0,"escalations":1,"product_lines":5,"tokens":10,"seconds":3}
EOF

rc=0
(cd "$WORK" && bash "$REPORT") > "$OUT" 2>&1 || rc=$?
[ "$rc" = 0 ] || fail "bench/report.sh exited $rc"

# cell <row> <column regex>: the cell of the table's row whose first cell is <row>, in the column whose heading
# matches <column regex>, ignoring case. Backticks and asterisks around a cell don't count.
cell() {
  awk -v row="$1" -v col="$2" '
    function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
    { sub(/\r$/, "") }
    !/^\|/ { next }
    { n = split($0, f, "|") }
    !hdr { hdr = 1; for (i = 2; i < n; i++) h[i] = tolower(trim(f[i])); next }
    trim(f[2]) ~ /^:?-+:?$/ { next }
    trim(f[2]) == row { for (i = 2; i < n; i++) if (h[i] ~ tolower(col)) { print trim(f[i]); exit } }
  ' "$OUT"
}
# expect <row> <column regex> <number>: the cell holds that number.
expect() {
  local got
  got="$(cell "$1" "$2")"
  awk -v a="$got" -v b="$3" 'BEGIN { exit !(a ~ /^-?[0-9]+(\.[0-9]+)?$/ && a + 0 == b + 0) }' \
    || fail "row $1, column /$2/: expected $3, got '$got'"
}

[ "$(grep -c '^|' "$OUT")" = 4 ] || fail "the table hasn't a heading, a rule and one row for each of 2 variants"
expect v0 '^runs$' 3
expect v0 'merged' 2
expect v0 'fail' 1
expect v0 'amend' 0
expect v0 'escalat' 0
expect v0 'product' 20
expect v0 'tokens' 200
expect v0 'seconds' 2.5
expect touches '^runs$' 2
expect touches 'merged' 0
expect touches 'fail' 1.5
expect touches 'amend' 0.5
expect touches 'escalat' 1
expect touches 'product' 5.5
expect touches 'tokens' 15
expect touches 'seconds' 3.5
exit 0
