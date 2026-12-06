#!/usr/bin/env bash
# #228: Given a new repo, when setup.sh runs, then the repo has the label factory:no-lock, and .factory/config
# names EVALS_DIR.
# "Names": a line of the config has the word EVALS_DIR.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
state_is '.labels["factory:no-lock"].name == "factory:no-lock"'
grep -qw 'EVALS_DIR' "$WORK/.factory/config" || fail ".factory/config doesn't name EVALS_DIR"
exit 0
