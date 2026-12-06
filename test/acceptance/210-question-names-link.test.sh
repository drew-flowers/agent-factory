#!/usr/bin/env bash
# #210: Given shape's Workflow, then it says that each question names its link, and says why the intent, the repo
# and good practice don't settle it.
# "Says": one paragraph or list item of the Workflow (see 210-lib.sh) says that each (or every) question names its
# link, and says why the intent, the repo and good practice (or sound technical principles) don't settle it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said -p "that each question names its link, and says why the intent, the repo and good practice don't settle it" \
  '\b(each|every) question\b[^.]*\bnames?\b[^.]*\blink\b' \
  "\\bwhy\\b[^.]*\\bintent\\b[^.]*\\brepo\\b[^.]*\\b(good practice|sound technical principles)\\b[^.]*\\b(don't|do not|can't|cannot|doesn't|does not)\\b[^.]*\\bsettle"
exit 0
