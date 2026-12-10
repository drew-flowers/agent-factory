#!/usr/bin/env bash
# #176, #228: Given DOCS_DIR=docs and a passing risk:low PR into a milestone branch that adds notes.md, when the gate
# runs, then it merges and flags a reason that says "Markdown" and names notes.md. A reason about Markdown outside
# the docs says "Markdown".
# Other PRs add Markdown files outside docs that a check on the name could miss: in a folder whose name starts with
# "docs", a file docs.md, in a docs folder that isn't at the root, at depth, and with spaces. With
# DOCS_DIR=documentation, a PR that adds docs/x.md is flagged.
# A PR that moves a .md file to a path outside DOCS_DIR is flagged with the new path: a spec moved out of the docs, a
# Markdown file moved from outside the docs to another path outside them, and README.md with a line added on the
# way, which git still sees as a rename.
# Into the trunk, with AUTO_MERGE=on, a PR that adds notes.md doesn't merge, and gets the same reason as the PR into
# a milestone branch, as its only reason.
# No reason about Markdown outside the docs: for a PR that changes an existing README.md, into milestone-2 or into
# the trunk with AUTO_MERGE=on, where the gate would merge it, or that changes notes/old.md, at depth; for a PR
# that adds docs/specs/x.md into milestone-2, or docs/x.md, which isn't one of the docs that the gate flags as
# touched, into the trunk with AUTO_MERGE=on: the gate would merge it.
# #228: nor for a PR that adds a Markdown file in EVALS_DIR, into milestone-2, where the gate merges it and flags its
# reasons: evals/case.md or evals/a b/deep case.md with EVALS_DIR unset; prose-evals/case.md with EVALS_DIR set to
# prose-evals or prose-evals/ in the trunk's config; and evals/case.md in the PR for an issue with no lock. The rule
# still holds outside EVALS_DIR: a PR that adds evals-old/case.md or src/evals/case.md, or that adds evals/case.md
# when EVALS_DIR=prose-evals, gets a reason that names the file.
# The trunk holds docs/specs/area.md and notes/old.md besides README.md.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/30-lib.sh"
source "$(dirname "$0")/176-lib.sh"
source "$(dirname "$0")/228-lib.sh"

# md_main <name> <AUTO_MERGE> <DOCS_DIR> [EVALS_DIR]: name a commit of main, from start, with these settings and the
# files above, then the PR's lock and implementation on it.
md_main() {
  gc_at start
  gc_set AUTO_MERGE "$2"
  gc_set DOCS_DIR "$3"
  [ $# -lt 4 ] || gc_set EVALS_DIR "$4"
  mkdir -p "$WORK/docs/specs" "$WORK/notes"
  echo "# A spec" > "$WORK/docs/specs/area.md"
  echo "# Old notes" > "$WORK/notes/old.md"
  gc_name "$1"; gc_lock "$1"
}
# md_head <main> <name> add|change <path>, or md_head <main> <name> move <path> <new path> [changed]: name a head on
# <main>'s implementation that does one thing to the file, as md_pr does. "changed" also adds a line to the moved
# file.
md_head() {
  gc_at "$1-impl"
  case "$3" in
    add | change) mkdir -p "$(dirname "$WORK/$4")"; echo "new text" >> "$WORK/$4" ;;
    move) mkdir -p "$(dirname "$WORK/$5")"; g mv "$4" "$5"
          [ "${6:-}" != changed ] || echo "new text" >> "$WORK/$5" ;;
  esac
  gc_name "$2"
}

gc_repo off
md_main off off docs
md_main on on docs
md_main documentation off documentation
md_main prose off docs prose-evals
md_main prose-slash off docs prose-evals/
added=(notes.md docs-old/notes.md docs.md src/docs/notes.md a/b/c/notes.md "my notes/new notes.md")
for i in "${!added[@]}"; do md_head off "add$i" add "${added[$i]}"; done
md_head off change-readme change README.md
md_head on on-change-readme change README.md
md_head off change-old change notes/old.md
md_head documentation docs-x add docs/x.md
md_head off specs-x add docs/specs/x.md
md_head on on-docs-x add docs/x.md
md_head on on-notes add notes.md
md_head off move-spec move docs/specs/area.md notes/area.md
md_head off move-old move notes/old.md archive/old.md
md_head off move-readme move README.md about/README.md changed
evals=(evals/case.md "evals/a b/deep case.md" evals-old/case.md src/evals/case.md)
for i in "${!evals[@]}"; do md_head off "evals$i" add "${evals[$i]}"; done
md_head prose prose-case add prose-evals/case.md
md_head prose-slash prose-slash-case add prose-evals/case.md
md_head prose prose-evals-case add evals/case.md
# As nolock_repo and nolock_branch make them, with evals/case.md.
gc_at start
mkdir -p "$WORK/notes" "$WORK/evals" "$WORK/test/unit"
printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/unit/tool.test.sh"
echo "# Guide" > "$WORK/notes/guide.md"
echo '{"case": 0}' > "$WORK/evals/old.json"
printf '#!/usr/bin/env bash\necho a tool\n' > "$WORK/tool.sh"
gc_name nolock
echo "more prose" >> "$WORK/README.md"
echo "more guidance" >> "$WORK/notes/guide.md"
echo '{"case": 1}' > "$WORK/evals/new.json"
echo "# A case" > "$WORK/evals/case.md"
gc_name nolock-case
gc_save

# flag_case <main> <head> <path>: the PR into milestone-2 merges, and the gate flags <path> as Markdown.
flag_case() {
  ( gc_pr "$1" "$1-lock" "$2" milestone-2
    fx_gate 9
    expect_md_flag "$3"
  ) || { echo "in the case: a PR that adds or moves $3, on $1" >&2; exit 1; }
}
# none_case <main> <head> main|milestone-2 <what>: the PR merges, or would merge into the trunk, with no reason about
# Markdown.
none_case() {
  ( gc_pr "$1" "$1-lock" "$2" "$3"
    if [ "$3" = main ]; then
      fx_gate 9 --dry-run
      expect_status 0
      expect_line "GATE: WOULD MERGE into main"
    else
      fx_gate 9
      expect_milestone_merge
    fi
    expect_no_md_reason
  ) || { echo "in the case: a PR into $3 that $4, on $1" >&2; exit 1; }
}

for i in "${!added[@]}"; do flag_case off "add$i" "${added[$i]}"; done
flag_case documentation docs-x docs/x.md
flag_case off move-spec notes/area.md
flag_case off move-old archive/old.md
flag_case off move-readme about/README.md

flag_case on on-notes notes.md
same="$(md_reasons "$FX/flags" | sed 's/[[:space:]]*$//')"
( gc_pr on on-lock on-notes
  fx_gate 9
  state_is '.pulls["9"].merged == false'
  expect_one_owner_reason "$same"
) || { echo "in the case: the PR into the trunk that adds notes.md" >&2; exit 1; }

none_case off change-readme milestone-2 "changes README.md"
none_case on on-change-readme main "changes README.md"
none_case off change-old milestone-2 "changes notes/old.md"
none_case off specs-x milestone-2 "adds docs/specs/x.md"
none_case on on-docs-x main "adds docs/x.md"

none_case off evals0 milestone-2 "adds evals/case.md"
none_case off evals1 milestone-2 "adds evals/a b/deep case.md"
none_case prose prose-case milestone-2 "adds prose-evals/case.md, EVALS_DIR=prose-evals"
none_case prose-slash prose-slash-case milestone-2 "adds prose-evals/case.md, EVALS_DIR=prose-evals/"
flag_case off evals2 evals-old/case.md
flag_case off evals3 src/evals/case.md
flag_case prose prose-evals-case evals/case.md

( gc_pr nolock - nolock-case milestone-2
  fx_gate 9
  expect_flags "- issue #5 has no locked tests"
  ! grep -qi 'markdown' "$OUT" || fail "the gate gave a reason about Markdown"
) || { echo "in the case: the PR for an issue with no lock that adds evals/case.md" >&2; exit 1; }
exit 0
