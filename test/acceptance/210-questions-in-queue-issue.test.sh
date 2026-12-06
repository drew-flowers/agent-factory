#!/usr/bin/env bash
# #210: Given shape's Workflow, then it says to record each question in the queue issue, under `## Questions`, with
# the link that it is about.
# "Says": one paragraph or list item of the Workflow (see 210-lib.sh) says to record (or write, note, list, add)
# each (or every) question in the queue issue, under the heading "## Questions", with its link (or the link).
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said -p "to record each question in the queue issue, under \`## Questions\`, with the link that it is about" \
  '\b(record|write|note|list|add)s?\b[^.]*\b(each|every) question\b' '\bqueue issue\b' \
  '\bunder\b[^.]*## Questions\b' '\b(its|the) link\b'
exit 0
