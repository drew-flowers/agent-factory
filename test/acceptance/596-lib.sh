# shellcheck shell=bash
# For #596's tests of the gate on a refactor issue: issue 5, labelled factory:refactor, and PR 9 for it, with no lock
# tag. One fixture, from 30-lib.sh: main with AUTO_MERGE=off (named start) and with AUTO_MERGE=on (named on). Both
# hold tool.sh, two acceptance tests and a helper in test/acceptance/. The check writes no line for a test that holds
# NOLINE, a fail line for one that holds FAILLINE and a pass line for each other, and exits 1 when the checkout has a
# file named check-fails.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/30-lib.sh"

T1=test/acceptance/1.test.sh
T2=test/acceptance/2.test.sh
HELPER=test/acceptance/lib.sh

# rf_repo: build the two mains. The caller adds the heads of its cases, then calls gc_save.
rf_repo() {
  gc_repo off
  cat > "$WORK/.factory/check.sh" <<'CHECK'
#!/usr/bin/env bash
cd "$1" || exit 1
while IFS= read -r -d '' f; do
  if grep -q NOLINE "$f"; then continue; fi
  if grep -q FAILLINE "$f"; then echo "fail $f"; else echo "pass $f"; fi
done < <(find test -type f -print0) > "${FACTORY_RESULTS:-/dev/null}"
[ ! -e check-fails ]
CHECK
  gc_file tool.sh 'echo a tool'
  gc_file "$T1" 'exit 0 # one'
  gc_file "$T2" 'exit 0 # two'
  gc_file "$HELPER" '# helpers of the tests'
  gc_name start
  gc_set AUTO_MERGE on; gc_name on
}

# rf_head <name> <command>...: a head named <name> on top of start: what <command> changes in the clone.
rf_head() {
  local name="$1"
  shift
  gc_at start
  "$@"
  gc_name "$name"
}

# rf_body <path>...: an issue body whose "## Locked tests" section names each path in backticks.
rf_body() {
  local p
  printf '## Goal\nMove code.\n\n## Locked tests\n'
  for p in "$@"; do printf -- '- `%s`: rename.\n' "$p"; done
  printf '\n## Risk\n- none\n'
}

# rf_pr <head> [base] [main] [body]: PR 9 with the head <head> into <base>, milestone-2 unless given, over the main
# <main>, start unless given. Issue 5 is risk:low, factory:review and factory:refactor, with the body <body>.
rf_pr() {
  gc_pr "${3:-start}" - "$1" "${2:-milestone-2}"
  gc_labels risk:low factory:review factory:refactor
  fx_state --arg b "${4:-}" '.issues["5"].body = $b'
}

# rf_reasons: the reasons that the gate gave, the lines that start with "- ".
rf_reasons() { grep -E '^- ' "$OUT"; }

# rf_not_merged: PR 9 didn't merge.
rf_not_merged() { state_is '.pulls["9"].merged == false'; }

# rf_refused <text>...: the gate exited 1, said NOT READY, didn't merge, and its reasons hold each <text>.
rf_refused() {
  local t
  expect_status 1
  expect_line "GATE: NOT READY"
  rf_not_merged
  for t in "$@"; do rf_reasons | grep -qF -- "$t" || fail "no reason holds: $t"; done
}

# rf_owner <text>...: the gate exited 2, said NEEDS OWNER, didn't merge, labelled issue 5 factory:needs-human, and its
# reasons hold each <text>.
rf_owner() {
  local t
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  rf_not_merged
  state_is '.issues["5"].labels | map(.name) | index("factory:needs-human") != null'
  for t in "$@"; do rf_reasons | grep -qF -- "$t" || fail "no reason holds: $t"; done
}

# rf_merged: the gate merged PR 9 into milestone-2.
rf_merged() {
  expect_status 0
  expect_line "GATE: MERGED into milestone-2"
  state_is '.pulls["9"].merged == true'
}
