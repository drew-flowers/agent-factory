#!/usr/bin/env bash
# #210: Given shape's Workflow, then it tells the agent to note the source of each link. A source is a doc that the
# agent quotes, a file that it names, or a guess that it marks `(agent)`.
# "Tells": one paragraph or list item of the Workflow (see 210-lib.sh) says to note (or record, give, write, mark)
# the source of each (or every) link, and names the three kinds: a doc that it quotes, a file that it names, and a
# guess that it marks "(agent)".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said -p "to note the source of each link: a doc it quotes, a file it names, or a guess marked (agent)" \
  '\b(note|record|give|write|mark)s?\b[^.]*\bsources?\b' '\bsources?\b[^.]*\b(each|every) link\b' \
  '\bdocs?\b[^.]*\bquot' '\bfiles?\b[^.]*\bnam' '\bguess(es)?\b[^.]*\bmark' '\(agent\)'
exit 0
