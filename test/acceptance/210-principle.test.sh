#!/usr/bin/env bash
# #210: Given shape's Workflow, then it gives the principle: look downstream from the intent, bring in good practice,
# and build in a way that later agent sessions can build on.
# "Gives": one sentence of the Workflow (see 210-lib.sh) says to look downstream from the intent, to bring in good
# practice, and to build in a way that later agent sessions can build on.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said "the principle: look downstream from the intent, bring in good practice, and build so that later agent \
sessions can build on it" \
  '\blook\b[^.]*\bdownstream from the intent\b' '\bbring in good practice\b' \
  '\bbuild\b[^.]*\blater agent sessions\b[^.]*\bbuild on\b'
exit 0
