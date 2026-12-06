#!/usr/bin/env bash
# #210: Given shape's Workflow, then it says that a small change's playback is one line: "This serves <a Core line>.
# It keeps <an invariant>."
# "Says": one paragraph or list item of the Workflow (see 210-lib.sh) names a small change, its playback, one line,
# and the line "This serves <a Core line>. It keeps <an invariant>.", in any case.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said -p "that a small change's playback is one line: \"This serves <a Core line>. It keeps <an invariant>.\"" \
  '\bsmall\b' '\bplayback\b' '\bone line\b' 'This serves <a Core line>\. It keeps <an invariant>\.'
exit 0
