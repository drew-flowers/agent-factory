#!/usr/bin/env bash
# The docs settings come only from the trunk's .factory/config, not the caller's shell: with SPECS_DIR=elsewhere in
# the shell and no setting in the config, a change under docs/specs is still flagged.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_pr_change 5 9 docs/specs/area.md "Some text."
(cd "$WORK" && SPECS_DIR=elsewhere DOCS_DIR=elsewhere ADRS_DIR=elsewhere bash "$GATE" 9 --dry-run) > "$OUT" 2>&1 \
  || true
grep -F "touches the docs:" "$OUT" | grep -qF docs/specs/area.md || fail "the shell's SPECS_DIR changed what the gate flags"
exit 0
