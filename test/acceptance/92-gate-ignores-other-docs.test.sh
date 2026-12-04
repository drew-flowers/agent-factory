#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #92: Given a PR that changes only docs/guide.md, with the default settings, then the gate prints no
# "touches the docs:" line.
# Also docs/specs.md and docs/adrsx/1.md, whose names start like the docs folders but aren't in them. The PR is
# otherwise ready, into the trunk with AUTO_MERGE=on, so the gate merges it.
source "$(dirname "$0")/../lib/factory.sh"
for f in docs/guide.md docs/specs.md docs/adrsx/1.md; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    fx_pr_change 5 9 "$f" "Some notes."
    fx_gate 9
    expect_status 0
    ! grep -qF "touches the docs:" "$OUT" || fail "the gate flagged $f: $(grep -F 'touches the docs:' "$OUT")"
  ) || { echo "with $f" >&2; exit 1; }
done
exit 0
