#!/usr/bin/env bash
# Add the factory to a git repo with a GitHub remote: config, check stub, the bans rule and its empty list, test lock
# hook, the lock and clean-up workflows, the docs folders, labels.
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
# The rule that reports banned text, and an empty list of bans. The check runs each executable in .factory/rules/.
mkdir -p .factory/rules
[ -e .factory/rules/bans.sh ] && echo "kept .factory/rules/bans.sh" \
  || { cp "$T/rules/bans.sh" .factory/rules/bans.sh; chmod +x .factory/rules/bans.sh; echo "added .factory/rules/bans.sh"; }
put bans .factory/bans
put lock-acceptance.sh .claude/hooks/lock-acceptance.sh
# Cloud sessions can't push tags or delete branches, so these workflows do it for them.
put factory-lock.yml .github/workflows/factory-lock.yml
put factory-cleanup.yml .github/workflows/factory-cleanup.yml
# The docs, at the paths the config sets. eval, as macOS's bash 3.2 sources a process substitution as nothing.
# $'...' puts a real CR in the pattern, because BSD sed reads \r as r.
# Only the config sets them: a value from the shell could point outside the repo.
unset DOCS_DIR SPECS_DIR ADRS_DIR
eval "$(sed $'s/\r$//' .factory/config)"
DOCS_DIR="${DOCS_DIR:-docs}"; SPECS_DIR="${SPECS_DIR:-docs/specs}"; ADRS_DIR="${ADRS_DIR:-docs/adrs}"
mkdir -p "$DOCS_DIR" "$SPECS_DIR" "$ADRS_DIR"
put docs-README.md "$DOCS_DIR/README.md"
put roadmap.md "$DOCS_DIR/roadmap.md"
[ -e "$SPECS_DIR/.gitkeep" ] && echo "kept $SPECS_DIR/.gitkeep" || { : > "$SPECS_DIR/.gitkeep"; echo "added $SPECS_DIR/.gitkeep"; }
[ -e "$ADRS_DIR/.gitkeep" ] && echo "kept $ADRS_DIR/.gitkeep" || { : > "$ADRS_DIR/.gitkeep"; echo "added $ADRS_DIR/.gitkeep"; }
if [ -e .claude/settings.json ]; then
  grep -q lock-acceptance .claude/settings.json \
    || echo "WARNING: add the hook from $T/settings.json to .claude/settings.json by hand" >&2
else
  put settings.json .claude/settings.json
fi
grep -qs '^\.factory/' .gitattributes || cat "$T/gitattributes" >> .gitattributes
if ! { [ -f CLAUDE.md ] && grep -q '^## Factory' CLAUDE.md; }; then
  # After any text already there: end its last line, then one blank line.
  if [ -s CLAUDE.md ]; then
    [ -z "$(tail -c 1 CLAUDE.md)" ] || echo >> CLAUDE.md
    echo >> CLAUDE.md
  fi
  cat "$T/CLAUDE-factory.md" >> CLAUDE.md
fi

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
label factory:needs-refinement 5319E7 "Waiting for /shape: not for builders"
label type:bug D73A4A "Breaks behaviour the owner approved"
label risk:low C2E0C6 "Tests can prove it and mistakes are cheap"
label risk:high B60205 "Always needs the owner"
echo "labels ready. Next: edit .factory/check.sh, then commit .factory, .claude, .github, the docs and CLAUDE.md."
