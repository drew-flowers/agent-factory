#!/usr/bin/env bash
# drill, a trainer for mental arithmetic, whose spec has a Core: a learner gets faster without getting less
# accurate, measured as right answers per minute. The request names only a detail, the time limit for each sum,
# which the spec gives as 10 seconds with no derivation. GitHub has no issue and no milestone.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../drill.sh"
drill
