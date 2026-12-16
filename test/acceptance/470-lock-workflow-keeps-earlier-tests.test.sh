#!/usr/bin/env bash
# #470: Given a first lock's commit that modifies, deletes, renames, or changes the mode or the type of a file that
# is in ACCEPTANCE_DIR at the base, with or without new files, when the lock workflow's script runs for its
# `factory-lock:` comment, then it makes no tag and replies with a comment that starts `factory-lock refused:` and
# names each such file.
# Edges: a file name with a space, a file name that starts with "-", a file in a folder under ACCEPTANCE_DIR, a
# change to the mode alone, a file that becomes a symbolic link, and a commit that adds no file. The cases are
# KEPT_CASES in 470-lib.sh.
# #470: skills/shape/templates/factory-lock.yml and .github/workflows/factory-lock.yml hold the same refusal: each
# case runs with each of the two files.
# The commit is one commit on top of the base and changes only files in ACCEPTANCE_DIR, so only the change to an
# earlier test can refuse it. Each case starts from the saved fixture "earlier", made by earlier_tests in
# 470-lib.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/470-lib.sh"

# refused <workflow> <case>: from the fixture, commit the case's change, run <workflow>'s script for its
# factory-lock: comment, and expect a refusal that names each earlier test that the commit changes.
refused() {
  fx_restore earlier
  kept_commit "$2"
  ask_lock "$1"
  expect_refused
  expect_names "$REFUSAL" "the reply"
}

fx_repo main on
earlier_tests
fx_save earlier

for wf in "$LOCK_WORKFLOW" "$ROOT/.github/workflows/factory-lock.yml"; do
  for c in $KEPT_CASES; do
    ( refused "$wf" "$c" ) || { echo "case: ${wf#"$ROOT/"}, $c" >&2; exit 1; }
  done
done
exit 0
