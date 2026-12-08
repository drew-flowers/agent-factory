#!/usr/bin/env bash
# PR #4 builds issue #3, labelled factory:no-lock, in milestone 1. The verifier passed the PR's head, and CI has
# finished. Milestone 1 has since moved on by a commit that touches no file of the PR, so the branch is behind its
# base, and the gate refuses it for that reason alone. The branch isn't checked out: only origin has it.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../landing.sh"
landing behind
