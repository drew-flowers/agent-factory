#!/usr/bin/env bash
# #210: Given shape's Workflow, then it says that the shortcut for a small, clear change skips the design
# conversation, not the chain.
# "Says": one sentence of the Workflow (see 210-lib.sh) names a small, clear change (or small and clear), says that
# it skips the design conversation, and after that says not (or never, doesn't, isn't) about the chain.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said "that the shortcut for a small, clear change skips the design conversation, not the chain" \
  '\bsmall(,| and)? clear\b' '\bskip' '\bdesign conversation\b' \
  "\\bdesign conversation\\b.*\\b(not|never|doesn't|does not|isn't)\\b[^.]*\\bchain\\b"
exit 0
