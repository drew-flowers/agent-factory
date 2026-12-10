#!/usr/bin/env bash
# #92, #178: Given a PR that adds, changes or removes one of the docs, then the gate's output has a line that
# contains "touches the docs:" and names the file. The PR gets factory:flagged when it merges, as for a protected
# path.
# "The docs", with the default settings: files under docs/specs and docs/adrs, and docs/README.md and
# docs/roadmap.md. The trunk, main, already has one of each. Each of these cases is a PR into milestone-2 that does
# one thing: adds a spec or an ADR, changes each of the 4 files, removes a spec, or renames an ADR out of docs/adrs.
# "Merges": the PR is merged and issue 5 has factory:flagged. Another case is a PR into the trunk, with
# AUTO_MERGE=on, that changes the roadmap: the gate sends it to the owner with the same line.
# A PR that changes only docs/guide.md, with the default settings, gets no "touches the docs:" line. Nor do
# docs/specs.md and docs/adrsx/1.md, whose names start like the docs folders but aren't in them. Each PR is
# otherwise ready, into the trunk with AUTO_MERGE=on, so the gate merges it.
# The settings: given SPECS_DIR=design/specs, a change under design/specs/ gets the line, and a change under
# docs/specs/ doesn't. DOCS_DIR=design moves the index and roadmap, so design/roadmap.md gets the line and
# docs/roadmap.md doesn't. ADRS_DIR=decisions does the same for decisions/ and docs/adrs/. The trunk's
# .factory/config sets each, and each PR is otherwise ready, into the trunk with AUTO_MERGE=on.
# #178: only the trunk's .factory/config sets DOCS_DIR, SPECS_DIR and ADRS_DIR for the gate, not the caller's
# shell. With no setting in the config and one of them set to elsewhere in the shell, a change to one of the docs
# under that folder is still flagged.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/30-lib.sh"

gc_repo off
# The trunk with one of each of the docs, and AUTO_MERGE=off, then on.
mkdir -p "$WORK/docs/specs" "$WORK/docs/adrs"
echo "# Index" > "$WORK/docs/README.md"
echo "# Roadmap" > "$WORK/docs/roadmap.md"
echo "# A spec" > "$WORK/docs/specs/area.md"
echo "# A decision" > "$WORK/docs/adrs/0001-one.md"
gc_name docs; gc_lock docs
gc_at docs; gc_set AUTO_MERGE on; gc_name docs-on; gc_lock docs-on
gc_file docs/roadmap.md "# Roadmap, changed"; gc_name docs-on-roadmap
# doc_head <name> <op> <path> [new path]: on the implementation of docs, a head that does <op> to <path>.
doc_head() {
  gc_at docs-impl
  case "$2" in
    add | change) mkdir -p "$(dirname "$WORK/$3")"; echo "new text" >> "$WORK/$3" ;;
    remove) g rm -q "$3" ;;
    rename) mkdir -p "$(dirname "$WORK/$4")"; g mv "$3" "$4" ;;
  esac
  gc_name "$1"
}
doc_head add-spec add docs/specs/new-area.md
doc_head add-adr add docs/adrs/0002-two.md
doc_head change-index change docs/README.md
doc_head change-roadmap change docs/roadmap.md
doc_head change-spec change docs/specs/area.md
doc_head change-adr change docs/adrs/0001-one.md
doc_head remove-spec remove docs/specs/area.md
doc_head rename-adr rename docs/adrs/0001-one.md notes/0001-one.md
# The plain trunk with AUTO_MERGE=on, and with each setting, or with no docs setting.
gc_at start; gc_set AUTO_MERGE on; gc_name on; gc_lock on
for p in docs/guide.md docs/specs.md docs/adrsx/1.md; do
  gc_at on-impl; gc_file "$p" "Some notes."; gc_name "other-${p//\//-}"
done
# setting_trunk <name> <setting> <value> <path>...: a trunk with AUTO_MERGE=on and <setting>=<value>, and a head on it
# for each <path>, that changes it to "Some text.".
setting_trunk() {
  local name="$1" key="$2" value="$3" p
  shift 3
  gc_at on
  if [ "$key" = none ]; then gc_drop '^(DOCS_DIR|SPECS_DIR|ADRS_DIR)='; else gc_set "$key" "$value"; fi
  gc_name "$name"; gc_lock "$name"
  for p in "$@"; do gc_at "$name-impl"; gc_file "$p" "Some text."; gc_name "$name-${p//\//-}"; done
}
setting_trunk specs SPECS_DIR design/specs design/specs/area.md docs/specs/area.md
setting_trunk docsdir DOCS_DIR design design/roadmap.md docs/roadmap.md
setting_trunk adrs ADRS_DIR decisions decisions/0001-one.md docs/adrs/0001-one.md
setting_trunk none none - docs/README.md docs/roadmap.md docs/specs/area.md docs/adrs/0001-one.md
gc_save

# flag_case <head> <path>: the PR into milestone-2 merges, and the gate flags <path> as one of the docs.
flag_case() {
  ( gc_pr docs docs-lock "$1" milestone-2
    fx_gate 9
    expect_status 0
    expect_line "GATE: MERGED into milestone-2"
    grep -F "touches the docs:" "$OUT" | grep -qF "$2" || fail "no line has 'touches the docs:' and $2"
    state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'
  ) || { echo "in the case: $1 $2" >&2; exit 1; }
}
flag_case add-spec docs/specs/new-area.md
flag_case add-adr docs/adrs/0002-two.md
flag_case change-index docs/README.md
flag_case change-roadmap docs/roadmap.md
flag_case change-spec docs/specs/area.md
flag_case change-adr docs/adrs/0001-one.md
flag_case remove-spec docs/specs/area.md
flag_case rename-adr docs/adrs/0001-one.md

( gc_pr docs-on docs-on-lock docs-on-roadmap
  fx_gate 9 --dry-run
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  grep -F "touches the docs:" "$OUT" | grep -qF docs/roadmap.md || fail "no line has 'touches the docs:' and docs/roadmap.md"
) || { echo "in the case: a PR into the trunk" >&2; exit 1; }

for f in docs/guide.md docs/specs.md docs/adrsx/1.md; do
  ( gc_pr on on-lock "other-${f//\//-}"
    fx_gate 9
    expect_status 0
    ! grep -qF "touches the docs:" "$OUT" || fail "the gate flagged $f: $(grep -F 'touches the docs:' "$OUT")"
  ) || { echo "with $f" >&2; exit 1; }
done

# setting_case <trunk> <setting> <value> <path> <flagged: yes or no>
setting_case() {
  ( gc_pr "$1" "$1-lock" "$1-${4//\//-}"
    fx_gate 9 --dry-run
    if [ "$5" = yes ]; then
      grep -F "touches the docs:" "$OUT" | grep -qF "$4" || fail "no line has 'touches the docs:' and $4"
    else
      ! grep -qF "touches the docs:" "$OUT" || fail "the gate flagged $4: $(grep -F 'touches the docs:' "$OUT")"
    fi
  ) || { echo "in the case: $*" >&2; exit 1; }
}
setting_case specs SPECS_DIR design/specs design/specs/area.md yes
setting_case specs SPECS_DIR design/specs docs/specs/area.md no
setting_case docsdir DOCS_DIR design design/roadmap.md yes
setting_case docsdir DOCS_DIR design docs/roadmap.md no
setting_case adrs ADRS_DIR decisions decisions/0001-one.md yes
setting_case adrs ADRS_DIR decisions docs/adrs/0001-one.md no

for c in DOCS_DIR:docs/README.md DOCS_DIR:docs/roadmap.md SPECS_DIR:docs/specs/area.md ADRS_DIR:docs/adrs/0001-one.md; do
  ( var="${c%%:*}"; path="${c#*:}"
    gc_pr none none-lock "none-${path//\//-}"
    (cd "$WORK" && env "$var=elsewhere" bash "$GATE" 9 --dry-run) > "$OUT" 2>&1 || true
    grep -F "touches the docs:" "$OUT" | grep -qF "$path" || fail "the shell's $var changed what the gate flags"
  ) || { echo "in the case: $c" >&2; exit 1; }
done
exit 0
