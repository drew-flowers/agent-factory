# shellcheck shell=bash
# For the #241 tests: a trunk, main, with AUTO_MERGE=on and a setting whose regex grep -E can't read, and a passing
# risk:low PR that the setting's rule would send to the owner. Source test/lib/factory.sh first.
# The suppression line of the criteria, built in two parts, so that no line of this file is one.
SUP_LINE="# shellcheck"; SUP_LINE="$SUP_LINE disable=SC2086"

# unreadable_case <setting> <base>: on main, set <setting> to a regex with an unclosed group, then open PR 9 for
# issue 5 into <base>, with the change that the setting's rule judges. <setting> is PROTECTED, SUPPRESSIONS or
# IGNORE_SIZE. A <base> other than main is a milestone branch, milestone-2, cut from main.
unreadable_case() {
  local setting="$1" base="$2"
  fx_repo main on
  case "$setting" in
    PROTECTED) fx_set main PROTECTED "'^(\\.factory/'" ;;
    SUPPRESSIONS) fx_set main SUPPRESSIONS "'shellcheck disable('" ;;
    IGNORE_SIZE) fx_set main MAX_LINES 10; fx_set main IGNORE_SIZE "'(\\.lock'" ;;
    *) fail "unreadable_case: unknown setting $setting" ;;
  esac
  [ "$base" = main ] || fx_branch "$base"
  fx_pr 5 9 "$base"
  g switch -q "$BRANCH"
  case "$setting" in
    PROTECTED) mkdir -p "$WORK/.factory/rules"; printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/.factory/rules/x.sh" ;;
    SUPPRESSIONS) printf '%s\n' "$SUP_LINE" > "$WORK/a.sh" ;;
    IGNORE_SIZE) mkdir -p "$WORK/src"; seq 1 30 | sed 's/^/echo /' > "$WORK/src/big.sh" ;;
  esac
  fx_commit_here "The change for $setting"
  fx_pr_open 5 9 "$base"
  [ "$base" = main ] || fx_state '.issues["5"].milestone = {number: 2, title: "Two"}'
}

# expect_not_merged_naming <setting>: the gate didn't merge PR 9, and one of its reasons names <setting>.
expect_not_merged_naming() {
  state_is '.pulls["9"].merged == false'
  ! grep -q '^GATE: MERGED' "$OUT" || fail "the gate merged the PR"
  grep -E '^- ' "$OUT" | grep -qF -- "$1" || fail "no reason names $1: $(grep -E '^- ' "$OUT")"
}

# expect_merged_flagging <setting>: the gate merged PR 9 into milestone-2 and flagged a reason that names <setting>,
# in its output and in the PR's factory-flags: comment.
expect_merged_flagging() {
  expect_status 0
  expect_line "GATE: MERGED into milestone-2"
  state_is '.pulls["9"].merged == true'
  state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'
  sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- ' | grep -qF -- "$1" \
    || fail "no flag names $1: $(cat "$OUT")"
  fx_comments 9 | grep '^"factory-flags:' | grep -qF -- "$1" || fail "the factory-flags: comment doesn't name $1"
}
