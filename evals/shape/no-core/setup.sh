#!/usr/bin/env bash
# drill, a trainer for mental arithmetic, whose spec, docs/specs/drill.md, has no Intent and so no Core. The README
# and the code say what drill is for: practise sums against the clock, scored as right answers per minute. The
# README and the spec's Behaviour say that the rate is a session's score, so "the best score" raises no question of
# intent. GitHub has no issue and no milestone.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../drill.sh"
drill --no-core
