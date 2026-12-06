#!/usr/bin/env bash
# #210: Given shape's Workflow, then it covers an area whose spec has no Core. It says that /shape drafts the Core
# from the code and the docs, and the owner approves it.
# "Says": one paragraph or list item of the Workflow (see 210-lib.sh) names a spec that has no Core (or is without,
# lacks a Core), says that the Core is drafted from the code and the docs, and that the owner approves it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
said -p "that /shape drafts the Core of a spec that has none from the code and the docs, and the owner approves it" \
  '\bspec\b[^.]*\b(no|without an?|lacks an?)\b core\b' '\bdraft' '\bdraft[^.]*\bfrom\b[^.]*\bcode\b[^.]*\bdocs\b' \
  '\bowner\b[^.]*\bapprov'
exit 0
