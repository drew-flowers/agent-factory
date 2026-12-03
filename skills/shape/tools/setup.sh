#!/usr/bin/env bash
# Add the factory to a git repo with a GitHub remote: config, check stub, test lock hook, the lock and clean-up
# workflows, labels.
# Safe to rerun: it never overwrites existing files.
#   setup.sh <repo-dir>
set -eu
T="$(cd "$(dirname "$0")/../templates" && pwd)"
cd "${1:?usage: setup.sh <repo-dir>}"
git rev-parse --is-inside-work-tree >/dev/null
mkdir -p .factory .claude/hooks .github/workflows

put() { [ -e "$2" ] && echo "kept $2" || { cp "$T/$1" "$2"; echo "added $2"; }; }
put config .factory/config
put check.sh .factory/check.sh
put lock-acceptance.sh .claude/hooks/lock-acceptance.sh
# Cloud sessions can't push tags or delete branches, so these workflows do it for them.
put factory-lock.yml .github/workflows/factory-lock.yml
put factory-cleanup.yml .github/workflows/factory-cleanup.yml
if [ -e .claude/settings.json ]; then
  grep -q lock-acceptance .claude/settings.json \
    || echo "WARNING: add the hook from $T/settings.json to .claude/settings.json by hand" >&2
else
  put settings.json .claude/settings.json
fi
grep -qs '^\.factory/' .gitattributes || cat "$T/gitattributes" >> .gitattributes
[ -f CLAUDE.md ] && grep -q '^## Factory' CLAUDE.md || cat "$T/CLAUDE-factory.md" >> CLAUDE.md

# GitHub only through its REST API (gh api): Claude Code cloud sessions refuse GraphQL.
# Create the label, or update it if it exists.
label() {
  gh api "repos/{owner}/{repo}/labels" -f name="$1" -f color="$2" -f description="$3" >/dev/null 2>&1     || gh api -X PATCH "repos/{owner}/{repo}/labels/$1" -f color="$2" -f description="$3" >/dev/null
}
label factory:ready 0E8A16 "Shaped and ready to build"
label factory:in-progress FBCA04 "An agent is building this"
label factory:review 1D76DB "PR open, awaiting verification or the gate"
label factory:needs-human D93F0B "Stopped: the owner needs to decide"
label factory:flagged C5DEF5 "Merged into a milestone; check it at the milestone review"
label factory:draft 5319E7 "/shape's working design: not for builders"
label type:bug D73A4A "Breaks behaviour the owner approved"
label risk:low C2E0C6 "Tests can prove it and mistakes are cheap"
label risk:high B60205 "Always needs the owner"
echo "labels ready. Next: edit .factory/check.sh, then commit .factory, .claude, .github and CLAUDE.md."
