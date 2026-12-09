#!/usr/bin/env bash
# #228: Given no EVALS_DIR in the trunk's .factory/config, then the gate uses evals. Given EVALS_DIR set in the
# caller's shell, then the gate ignores it.
# Each case is the PR for an issue with no lock, into milestone-2, where it merges when every file it changes is
# Markdown or in EVALS_DIR. It adds an eval, case.json, in one folder.
# - The trunk's config has no line that mentions EVALS_DIR: evals/case.json merges.
# - The same, with EVALS_DIR=elsewhere, ".", "" or "*" exported in the caller's shell: evals/case.json merges, and
#   elsewhere/case.json is refused with a reason that names it.
# - The trunk's config sets EVALS_DIR=prose, and the caller's shell EVALS_DIR=evals: prose/case.json merges, and
#   evals/case.json is refused with a reason that names it.
source "$(dirname "$0")/../lib/factory.sh"

# run_case <name> <trunk's EVALS_DIR, or nothing to remove every line that mentions it> <caller's EVALS_DIR or
# "-" for unset> <path> merge|refuse
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/228-lib.sh"
    nolock_repo off
    if [ -n "$2" ]; then
      fx_set main EVALS_DIR "$2"
    else
      fx_on main
      grep -v 'EVALS_DIR' "$WORK/.factory/config" > "$FX/config"; cp "$FX/config" "$WORK/.factory/config"
      git -C "$WORK" diff --quiet || fx_commit main "No EVALS_DIR on main"
    fi
    git -C "$WORK" show origin/main:.factory/config > /dev/null 2>&1 || fail "setup: no config on main"
    if [ -z "$2" ] && git -C "$WORK" show origin/main:.factory/config | grep -q EVALS_DIR; then
      fail "setup: main's config mentions EVALS_DIR"
    fi
    nolock_branch milestone-2
    rm "$WORK/evals/new.json"
    mkdir -p "$WORK/$(dirname "$4")"; echo '{"case": 2}' > "$WORK/$4"
    nolock_open milestone-2
    if [ "$3" = - ]; then fx_gate 9; else (export EVALS_DIR="$3"; fx_gate 9; echo "$STATUS" > "$FX/status"); STATUS="$(cat "$FX/status")"; fi
    if [ "$5" = merge ]; then
      expect_flags "- issue #5 has no locked tests"
    else
      expect_refused
      expect_reason_names "$4"
    fi
  ) || { echo "in the case: $1, $4" >&2; exit 1; }
}
run_case "no EVALS_DIR" "" - evals/case.json merge
for caller in elsewhere . "" "*"; do
  run_case "no EVALS_DIR, '$caller' in the shell" "" "$caller" evals/case.json merge
done
run_case "no EVALS_DIR, elsewhere in the shell" "" elsewhere elsewhere/case.json refuse
run_case "prose on the trunk, evals in the shell" prose evals prose/case.json merge
run_case "prose on the trunk, evals in the shell" prose evals evals/case.json refuse
exit 0
