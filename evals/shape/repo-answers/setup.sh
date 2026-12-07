#!/usr/bin/env bash
# drill, a trainer for mental arithmetic. The request asks that the learner choose how many sums a session has. The
# repo settles its details: the spec, docs/specs/drill.md, says that a session is 10 to 50 sums and 20 by default,
# and how drill treats an unknown option or a value that isn't a whole number, as bin/drill.sh does for --seed N.
# GitHub has no issue and no milestone.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../drill.sh"
drill
