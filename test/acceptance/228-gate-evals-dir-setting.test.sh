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
source "$(dirname "$0")/228-lib.sh"
source "$(dirname "$0")/30-lib.sh"

# evals_trunk <name> [EVALS_DIR]: name a commit of main, from start, with the files of nolock_repo, and EVALS_DIR
# set to <EVALS_DIR>, or, with none, no line that mentions EVALS_DIR.
evals_trunk() {
  gc_at start
  if [ $# -gt 1 ]; then gc_set EVALS_DIR "$2"; else gc_drop 'EVALS_DIR'; fi
  mkdir -p "$WORK/notes" "$WORK/evals" "$WORK/test/unit"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/unit/tool.test.sh"
  echo "# Guide" > "$WORK/notes/guide.md"
  echo '{"case": 0}' > "$WORK/evals/old.json"
  printf '#!/usr/bin/env bash\necho a tool\n' > "$WORK/tool.sh"
  gc_name "$1"
}
# evals_head <trunk> <path>: on <trunk>, the change of nolock_branch, without evals/new.json, and with <path>, an
# eval. Names it <trunk>-<the first folder of path>.
evals_head() {
  gc_at "$1"
  echo "more prose" >> "$WORK/README.md"
  echo "more guidance" >> "$WORK/notes/guide.md"
  mkdir -p "$WORK/$(dirname "$2")"; echo '{"case": 2}' > "$WORK/$2"
  gc_name "$1-${2%%/*}"
}

gc_repo off
evals_trunk none; evals_head none evals/case.json; evals_head none elsewhere/case.json
evals_trunk prose prose; evals_head prose prose/case.json; evals_head prose evals/case.json
gc_save

# run_case <name> <trunk: none or prose> <caller's EVALS_DIR or "-" for unset> <path> merge|refuse
run_case() {
  ( gc_pr "$2" - "$2-${4%%/*}" milestone-2
    git -C "$ORIGIN" show main:.factory/config > /dev/null 2>&1 || fail "setup: no config on main"
    if [ "$2" = none ] && git -C "$ORIGIN" show main:.factory/config | grep -q EVALS_DIR; then
      fail "setup: main's config mentions EVALS_DIR"
    fi
    if [ "$3" = - ]; then fx_gate 9; else (export EVALS_DIR="$3"; fx_gate 9; echo "$STATUS" > "$FX/status"); STATUS="$(cat "$FX/status")"; fi
    if [ "$5" = merge ]; then
      expect_flags "- issue #5 has no locked tests"
    else
      expect_refused
      expect_reason_names "$4"
    fi
  ) || { echo "in the case: $1, $4" >&2; exit 1; }
}
run_case "no EVALS_DIR" none - evals/case.json merge
for caller in elsewhere . "" "*"; do
  run_case "no EVALS_DIR, '$caller' in the shell" none "$caller" evals/case.json merge
done
run_case "no EVALS_DIR, elsewhere in the shell" none elsewhere elsewhere/case.json refuse
run_case "prose on the trunk, evals in the shell" prose evals prose/case.json merge
run_case "prose on the trunk, evals in the shell" prose evals evals/case.json refuse
exit 0
