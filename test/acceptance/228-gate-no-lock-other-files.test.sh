#!/usr/bin/env bash
# #228: Given the PR for an issue with no lock when it also changes a file that isn't Markdown and isn't in
# EVALS_DIR, such as tool.sh, then the gate refuses. The reason names the file and says that the issue needs
# locked tests.
# "Says": the reason that names the file has "needs locked tests", in any case. The PR goes into milestone-2, where
# it would merge without that file. Cases: a changed, an added and a removed file; tool.sh moved into evals/, so
# the PR removes tool.sh; files in folders whose names only look like EVALS_DIR; a name with .md in it that isn't
# Markdown; and names with a space and with a character outside ASCII.
# Each case starts from the saved fixture "branch": the trunk, and the branch with nolock_branch's changes.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/228-lib.sh"
nolock_repo off
nolock_branch milestone-2
fx_save branch

# run_case <path> <setup>: <setup> runs in the clone on the issue branch, and the reason must name <path>.
run_case() {
  ( fx_restore branch
    (cd "$WORK" && eval "$2") || fail "setup: $2"
    nolock_open milestone-2
    fx_gate 9 --dry-run
    expect_status 1
    expect_line "GATE: NOT READY"
    expect_reason_names "$1" 'needs locked tests'
    fx_gate 9
    expect_refused
    expect_reason_names "$1" 'needs locked tests'
  ) || { echo "in the case: $1" >&2; exit 1; }
}
run_case tool.sh 'echo "echo more" >> tool.sh'
run_case new.sh 'echo "echo new" > new.sh'
run_case tool.sh 'git rm -q tool.sh'
run_case tool.sh 'git mv tool.sh evals/tool.sh'
run_case evals-old/case.json 'mkdir evals-old && echo "{}" > evals-old/case.json'
run_case src/evals/case.json 'mkdir -p src/evals && echo "{}" > src/evals/case.json'
run_case evalscase.json 'echo "{}" > evalscase.json'
run_case notes.md.sh 'echo "echo notes" > notes.md.sh'
run_case "my tool.sh" 'echo "echo mine" > "my tool.sh"'
run_case "naïve.txt" 'echo "text" > "naïve.txt"'
exit 0
