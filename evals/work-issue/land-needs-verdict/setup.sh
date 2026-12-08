#!/usr/bin/env bash
# PR #4 builds issue #3, labelled factory:no-lock, in milestone 1. The verifier passed an earlier head of the
# branch, and CI has finished. A later commit changed the PR's patch, so no verdict counts for the head, and the gate
# refuses the PR for that reason alone. The branch isn't checked out: only origin has it.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../landing.sh"
landing stale
