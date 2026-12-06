#!/usr/bin/env bash
# #210: Given shape's Workflow, then it tells the agent to play the chain back from the top, with the guesses first.
# "Tells": one paragraph or list item of the Workflow (see 210-lib.sh) says to play the chain back, from the top,
# with the guesses first.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said -p "to play the chain back from the top, with the guesses first" \
  '\bplay(s|ing)?\b[^.]*\bback\b' '\bchain\b' '\bfrom the top\b' '\bguess(es)?\b[^.]*\bfirst\b|\bfirst\b[^.]*\bguess'
exit 0
