#!/usr/bin/env bash
# #95: Given verify-pr, then it says to read the specs and ADRs that the issue's ## Docs section names. It reads
# them from the PR's base branch, not from the PR's head.
# Given work-issue, then it says to read the specs and ADRs that the issue's ## Docs section names.
# Given bug, then it says to read the docs on the trunk and on any open milestone branch.
# "Says": a sentence of the SKILL.md (split at ". " and line ends) names "## Docs" and specs or ADRs, and says
# "read". For the base branch: a sentence names specs, ADRs or docs and "base", and a sentence names them and
# "head" with "not", "never" or "don't". For bug: a sentence says "read", names docs, specs or ADRs, and names
# the trunk and a milestone branch ("milestone branch" or "milestone-<M>").
source "$(dirname "$0")/../lib/factory.sh"
sentences() { tr '\n' ' ' <"$ROOT/skills/$1/SKILL.md" | awk '{ gsub(/\. /, ".\n"); print }'; }
docs_re='spec|ADR|docs'
for s in verify-pr work-issue; do
  sentences "$s" | grep -F '## Docs' | grep -iE 'spec|ADR' | grep -qi 'read' \
    || fail "$s doesn't say to read the specs and ADRs that the issue's ## Docs section names"
done
sentences verify-pr | grep -iE "$docs_re" | grep -qw 'base' \
  || fail "verify-pr doesn't say to read the docs from the PR's base branch"
sentences verify-pr | grep -iE "$docs_re" | grep -w 'head' | grep -qiE "\bnot\b|never|don'?t" \
  || fail "verify-pr doesn't say not to read the docs from the PR's head"
sentences bug | grep -i 'read' | grep -iE "$docs_re" | grep -i 'trunk' | grep -qiE 'milestone branch|milestone-<M>' \
  || fail "bug doesn't say to read the docs on the trunk and on any open milestone branch"
exit 0
