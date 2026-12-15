#!/usr/bin/env bash
# #30: Given an otherwise ready PR into the trunk, when one of the rules that send a PR to the owner applies, then
# the gate exits 2 and gives that rule as its one reason:
# - The trunk has AUTO_MERGE=off: "- AUTO_MERGE is off". The same when the PR's own config sets AUTO_MERGE=on,
#   since the config comes from the trunk: the gate exits 2 with that line.
# - The issue has no risk label: "- issue #5 isn't risk:low".
# - The issue has both risk:low and risk:high: one reason that starts "- issue #5 is risk:high". The test pins no
#   more of the line, because #388 adds the issue's reasons to it.
# - The PR changes CLAUDE.md, a protected path: "- touches protected paths: CLAUDE.md".
# Each of these runs dry, with AUTO_MERGE=on on the trunk but for the AUTO_MERGE cases.
# Given a PR into a milestone branch, and one of the rules applies, other than "AUTO_MERGE is off", then the gate
# merges the PR, lists the rule under "flags for the milestone review:", and gives no other flag. One case for each
# rule, with AUTO_MERGE=off on the trunk. The size rule went with ADR 0041 (#321).
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/30-lib.sh"

gc_repo off
gc_at start; gc_name off; gc_lock off
gc_file CLAUDE.md "Notes for Claude."; gc_name off-protected
gc_at off-impl
sed 's/^AUTO_MERGE=.*/AUTO_MERGE=on/' "$WORK/.factory/config" > "$FX/config"
grep -qx 'AUTO_MERGE=on' "$FX/config" || fail "couldn't set AUTO_MERGE=on"
gc_file .factory/config "$(cat "$FX/config")"; gc_name off-config
gc_at start; gc_set AUTO_MERGE on; gc_name on; gc_lock on
gc_file CLAUDE.md "Notes for Claude."; gc_name on-protected
gc_save

gc_pr off off-lock off-impl
fx_gate 9 --dry-run
expect_one_owner_reason "- AUTO_MERGE is off"

gc_pr off off-lock off-config
fx_gate 9 --dry-run
expect_status 2
expect_line "- AUTO_MERGE is off"

gc_pr on on-lock on-impl
gc_labels factory:review
fx_gate 9 --dry-run
expect_one_owner_reason "- issue #5 isn't risk:low"

gc_pr on on-lock on-impl
gc_labels risk:low risk:high factory:review
fx_gate 9 --dry-run
expect_status 2
expect_line "GATE: NEEDS OWNER"
reasons="$(grep -E '^- ' "$OUT" | sed 's/[[:space:]]*$//')"
[ "$(grep -c . <<<"$reasons")" = 1 ] || fail "expected one reason, got: $reasons"
case "$reasons" in "- issue #5 is risk:high"*) ;; *) fail "expected a reason that starts \"- issue #5 is risk:high\", got: $reasons" ;; esac

gc_pr on on-lock on-protected
fx_gate 9 --dry-run
expect_one_owner_reason "- touches protected paths: CLAUDE.md"

# milestone_case <name> <flag line>, with the setup in the case statement below.
milestone_case() {
  case "$1" in
    not-risk-low) gc_pr off off-lock off-impl milestone-2; gc_labels factory:review ;;
    risk-high) gc_pr off off-lock off-impl milestone-2; gc_labels risk:low risk:high factory:review ;;
    protected) gc_pr off off-lock off-protected milestone-2 ;;
  esac
  fx_gate 9
  expect_status 0
  expect_line "GATE: MERGED into milestone-2"
  state_is '.pulls["9"].merged == true'
  flags="$(sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- ' | sed 's/[[:space:]]*$//')"
  if [ "$1" = risk-high ]; then
    [ "$(grep -c . <<<"$flags")" = 1 ] || fail "case $1: expected one flag, got: $flags"
    case "$flags" in "$2"*) ;; *) fail "case $1: expected a flag that starts \"$2\", got: $flags" ;; esac
  else
    [ "$flags" = "$2" ] || fail "case $1: expected the one flag \"$2\", got: $flags"
  fi
}
milestone_case not-risk-low "- issue #5 isn't risk:low"
milestone_case risk-high "- issue #5 is risk:high"
milestone_case protected "- touches protected paths: CLAUDE.md"
exit 0
