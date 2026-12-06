#!/usr/bin/env bash
# #94: Given skills/shape/SKILL.md, then it doesn't mention SPEC.md or factory:draft, and it names
# factory:needs-refinement.
# Given /shape's workflow, then it says to commit changes to the docs to milestone-<M>, and to create that branch
# from the trunk if it doesn't exist. It says never to push to the trunk.
# Given /shape's workflow, then it says a spec's Intent quotes nobody.
# Given /shape's workflow, then it says to place ideas on the roadmap and detail a milestone only when the owner's
# request is about setting goals. It doesn't tell /shape to offer to detail the next milestone.
# Given the issue format in skills/shape/SKILL.md, then it has a "## Docs" section that names the specs and ADRs
# the issue builds on.
# "The workflow" is the "## Workflow" section. "Says": for the docs, a step names milestone-<M> and the docs, and
# says "doesn't exist" (or "does not exist"); a sentence says "never push" and names the trunk. For Intent, a
# sentence names Intent and says "quote". For goals, a sentence says "setting goals". "Offer to detail": no
# sentence has both "offer" and "detail". The issue format is the fenced block that has "## Goal"; its
# "## Docs" line is followed by text that names specs or ADRs.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/shape/SKILL.md"
! grep -qF "SPEC.md" "$f" || fail "SKILL.md mentions SPEC.md"
! grep -qF "factory:draft" "$f" || fail "SKILL.md mentions factory:draft"
grep -qF "factory:needs-refinement" "$f" || fail "SKILL.md doesn't name factory:needs-refinement"
wf="$(awk '/^## Workflow/{w=1; next} /^## /{w=0} w' "$f")"
# One sentence a line: split at ". " and at line ends.
sentences="$(tr '\n' ' ' <<<"$wf" | awk '{ gsub(/\. /, ".\n"); print }')"
grep -F 'milestone-<M>' <<<"$sentences" | grep -qiE "doesn'?t exist|does not exist" \
  || fail "no sentence of the workflow names milestone-<M> and says to create it if it doesn't exist"
grep -iE 'never push' <<<"$sentences" | grep -qi 'trunk' || fail "no sentence says never to push to the trunk"
grep -F 'Intent' <<<"$sentences" | grep -qi 'quote' || fail "no sentence says a spec's Intent quotes nobody"
grep -qi 'setting goals' <<<"$sentences" || fail "no sentence says ideas are placed only when setting goals"
grep -i 'offer' <<<"$sentences" | grep -qi 'detail' && fail "a sentence offers to detail a milestone: $(grep -i 'offer' <<<"$sentences" | grep -i 'detail')"
grep -F 'milestone-<M>' <<<"$sentences" | grep -qiE 'docs|spec' || fail "no sentence names milestone-<M> and the docs"
format="$(awk '/^```/{if (b) {if (g) {print buf; exit} b=0; buf=""; g=0} else b=1; next} b{buf=buf $0 "\n"; if ($0 ~ /^## Goal/) g=1}' "$f")"
[ -n "$format" ] || fail "no fenced block with ## Goal"
docs="$(awk '/^## Docs/{d=1; next} /^## /{d=0} d' <<<"$format")"
grep -qxF "## Docs" <<<"$format" || fail "the issue format has no ## Docs section"
grep -qiE 'spec|ADR' <<<"$docs" || fail "the ## Docs section doesn't name specs or ADRs"
exit 0
