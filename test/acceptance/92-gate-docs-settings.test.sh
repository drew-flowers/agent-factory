#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #92: Given SPECS_DIR=design/specs, then a change under design/specs/ gets the line, and a change under
# docs/specs/ doesn't.
# The trunk's .factory/config sets SPECS_DIR. Each PR is otherwise ready, into the trunk with AUTO_MERGE=on.
# Also: DOCS_DIR=design moves the index and roadmap, so design/roadmap.md gets the line and docs/roadmap.md
# doesn't. ADRS_DIR=decisions does the same for decisions/ and docs/adrs/.
source "$(dirname "$0")/../lib/factory.sh"
# run_case <setting> <value> <path> <flagged: yes or no>
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_set main "$1" "$2"
    fx_pr 5 9
    fx_pr_change 5 9 "$3" "Some text."
    fx_gate 9 --dry-run
    if [ "$4" = yes ]; then
      grep -F "touches the docs:" "$OUT" | grep -qF "$3" || fail "no line has 'touches the docs:' and $3"
    else
      ! grep -qF "touches the docs:" "$OUT" || fail "the gate flagged $3: $(grep -F 'touches the docs:' "$OUT")"
    fi
  ) || { echo "in the case: $*" >&2; exit 1; }
}
run_case SPECS_DIR design/specs design/specs/area.md yes
run_case SPECS_DIR design/specs docs/specs/area.md no
run_case DOCS_DIR design design/roadmap.md yes
run_case DOCS_DIR design docs/roadmap.md no
run_case ADRS_DIR decisions decisions/0001-one.md yes
run_case ADRS_DIR decisions docs/adrs/0001-one.md no
exit 0
