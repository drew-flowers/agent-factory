# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the tests of where setup.sh writes and what it keeps (#91, #104, #172, #215). Source test/lib/factory.sh first.
# These tests check files only. The labels that setup.sh makes are checked in 16-setup-new-repo.test.sh, with the
# fake gh. Here gh is a shell function that does nothing and succeeds, as the fake gh does for a label, so that
# no setup.sh run starts the fake gh's python.

# setup_new: a new repo with nothing in it, saved as the fixture "new". A case restores it with fx_restore new.
setup_new() {
  fx_new_repo
  fx_save new
}

# setup_run [NAME=value...]: run setup.sh on the clone, with each NAME=value in its environment and gh as a function
# that succeeds. Sets STATUS; the output is in $OUT.
setup_run() {
  STATUS=0
  (
    gh() { return 0; }
    export -f gh
    local a
    for a in "$@"; do export "${a?}"; done
    bash "$SETUP_SH" "$WORK"
  ) > "$OUT" 2>&1 || STATUS=$?
}
