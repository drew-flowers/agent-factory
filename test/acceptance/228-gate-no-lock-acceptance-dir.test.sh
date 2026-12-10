#!/usr/bin/env bash
# #228: Given the PR for an issue with no lock when it also changes a file in ACCEPTANCE_DIR, Markdown or not, then
# the gate refuses, and the reason names the file.
# The PR goes into milestone-2, where it would merge without that file. ACCEPTANCE_DIR is test/acceptance, from the
# template, and the trunk holds test/acceptance/old.md and evals/acceptance/old.md. Cases: a test, a Markdown file
# and a data file at depth that the PR adds; a Markdown file there that it changes and one that it removes; and,
# with ACCEPTANCE_DIR=evals/acceptance in the trunk's config, a Markdown file and an eval in that folder, which is
# inside EVALS_DIR.
# The trunk is built once for each ACCEPTANCE_DIR and saved, and each case starts from it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/228-lib.sh"

# trunk_fixture [ACCEPTANCE_DIR]: the name of the saved trunk for this ACCEPTANCE_DIR, or for none.
trunk_fixture() { local d="${1:-template}"; echo "trunk-${d//\//-}"; }

# trunk [ACCEPTANCE_DIR]: build the trunk, with ACCEPTANCE_DIR set in main's .factory/config if given, and save
# it.
trunk() {
  fx_restore empty
  nolock_repo off
  [ $# -lt 1 ] || fx_set main ACCEPTANCE_DIR "$1"
  fx_on main
  mkdir -p "$WORK/test/acceptance" "$WORK/evals/acceptance"
  echo "# Old notes" > "$WORK/test/acceptance/old.md"
  echo "# Old notes" > "$WORK/evals/acceptance/old.md"
  fx_commit main "Add notes in the acceptance folders"
  fx_branch milestone-2 main
  fx_save "$(trunk_fixture "$@")"
}
fx_save empty
trunk
trunk evals/acceptance

# run_case <path> <setup> [ACCEPTANCE_DIR]: <setup> runs in the clone on the issue branch, and a reason must name
# <path>. With an ACCEPTANCE_DIR, main's .factory/config sets it.
run_case() {
  ( fx_restore "$(trunk_fixture "${@:3}")"
    nolock_branch milestone-2
    (cd "$WORK" && eval "$2") || fail "setup: $2"
    nolock_open milestone-2
    fx_gate 9 --dry-run
    expect_status 1
    expect_line "GATE: NOT READY"
    expect_reason_names "$1"
    fx_gate 9
    expect_refused
    expect_reason_names "$1"
  ) || { echo "in the case: $1" >&2; exit 1; }
}
run_case test/acceptance/5.test.sh 'printf "#!/usr/bin/env bash\nexit 0\n" > test/acceptance/5.test.sh'
run_case test/acceptance/notes.md 'echo "# Notes" > test/acceptance/notes.md'
run_case test/acceptance/data/case.json 'mkdir -p test/acceptance/data && echo "{}" > test/acceptance/data/case.json'
run_case test/acceptance/old.md 'echo "more" >> test/acceptance/old.md'
run_case test/acceptance/old.md 'git rm -q test/acceptance/old.md'
run_case evals/acceptance/notes.md 'echo "# Notes" > evals/acceptance/notes.md' evals/acceptance
run_case evals/acceptance/case.json 'echo "{}" > evals/acceptance/case.json' evals/acceptance
exit 0
