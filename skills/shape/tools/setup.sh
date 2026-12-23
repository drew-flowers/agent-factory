#!/usr/bin/env bash
# Add the factory to a git repo with a GitHub remote: config, check stub, the bans rule and its empty list, the rules
# for comments and file size and the file that they source, test lock hook, the lock and clean-up workflows, the review
# rubric REVIEW.md, the docs folders, labels.
# Safe to rerun: it never overwrites existing files.
#   setup.sh <repo-dir>
set -eu
T="$(cd "$(dirname "$0")/../templates" && pwd)"
source "$T/../tools/labels.sh"
cd "${1:?usage: setup.sh <repo-dir>}"
git rev-parse --is-inside-work-tree >/dev/null
mkdir -p .factory .claude/hooks .github/workflows

put() { [ -e "$2" ] && echo "kept $2" || { cp "$T/$1" "$2"; echo "added $2"; }; }
put config .factory/config
put check.sh .factory/check.sh
put source-files.sh .factory/source-files.sh
mkdir -p .factory/rules
for rule in bans.sh comments.sh file-size.sh; do
  [ -e ".factory/rules/$rule" ] && echo "kept .factory/rules/$rule" \
    || { cp "$T/rules/$rule" ".factory/rules/$rule"; chmod +x ".factory/rules/$rule"; echo "added .factory/rules/$rule"; }
done
put bans .factory/bans
put lock-acceptance.sh .claude/hooks/lock-acceptance.sh
put factory-lock.yml .github/workflows/factory-lock.yml
put factory-cleanup.yml .github/workflows/factory-cleanup.yml
put REVIEW.md REVIEW.md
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
  if [ -s CLAUDE.md ]; then
    [ -z "$(tail -c 1 CLAUDE.md)" ] || echo >> CLAUDE.md
    echo >> CLAUDE.md
  fi
  cat "$T/CLAUDE-factory.md" >> CLAUDE.md
fi

# label <name>: create the label, or update it if it exists, with the colour and the description of labels.sh.
label() {
  local color description
  read -r color description <<<"$(label_style "$1")"
  gh api "repos/{owner}/{repo}/labels" -f name="$1" -f color="$color" -f description="$description" >/dev/null 2>&1 \
    || gh api -X PATCH "repos/{owner}/{repo}/labels/$1" -f color="$color" -f description="$description" >/dev/null
}
for name in factory:ready factory:in-progress factory:review factory:needs-human factory:flagged \
  factory:needs-refinement factory:no-lock factory:refactor type:bug risk:low risk:high; do
  label "$name"
done
echo "labels ready. Next: edit .factory/check.sh, then commit .factory, .claude, .github, REVIEW.md, the docs and CLAUDE.md."
