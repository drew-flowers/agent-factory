#!/usr/bin/env bash
# #249: Given a PR into the trunk that changes only docs/principles.md, when the gate runs, then it gives the reason
# "touches protected paths".
# The repo's .factory/config on the trunk is the template's, then this repo's, each with AUTO_MERGE=on. The PR is
# for an issue labelled factory:no-lock, so it needs no other file, and has a pass verdict. The reason is the line
# "- touches protected paths: docs/principles.md", and the gate prints "GATE: NEEDS OWNER" and exits 2.
for which in template repo; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/249-lib.sh"
    config="$ROOT/skills/shape/templates/config"; [ "$which" = template ] || config="$ROOT/.factory/config"
    principles_pr "$config"
    fx_gate 9 --dry-run
    expect_status 2
    expect_line "GATE: NEEDS OWNER"
    grep -E '^- ' "$OUT" | sed 's/[[:space:]]*$//' | grep -qxF -- "- touches protected paths: docs/principles.md" \
      || fail "no reason: - touches protected paths: docs/principles.md"
  ) || { echo "with the $which config" >&2; exit 1; }
done
exit 0
