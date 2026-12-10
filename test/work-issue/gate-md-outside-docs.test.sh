#!/usr/bin/env bash
# The gate's rule for new Markdown outside DOCS_DIR (#176), past its acceptance tests. It flags a name with a quote,
# a backslash or a tab in it, though git quotes such names. It reads DOCS_DIR with a trailing slash as the same
# folder. A file that already has a reason, as one of the docs in a SPECS_DIR outside DOCS_DIR or as a protected
# path, gets no second one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/30-lib.sh"
tab="$(printf '\t')"
quoted=('a"b.md' 'back\slash.md' "notes/a${tab}b.md")

# The fixture: the trunk with AUTO_MERGE=on, and a head on it for each quoted name; then the trunk with each
# setting, and a head on it that adds the file of the setting's case.
gc_repo on
gc_at start; gc_name on; gc_lock on
for i in "${!quoted[@]}"; do gc_at on-impl; gc_file "${quoted[$i]}" "Some text."; gc_name "quoted$i"; done
# setting_trunk <name> <setting> <value> <path>
setting_trunk() {
  gc_at on; gc_set "$2" "$3"; gc_name "$1"; gc_lock "$1"
  gc_file "$4" "Some text."; gc_name "$1-add"
}
setting_trunk docs DOCS_DIR docs/ docs/x.md
setting_trunk specs SPECS_DIR specs specs/x.md
setting_trunk protected PROTECTED "'^notes/'" notes/x.md
gc_save

# run_case <i>: a PR into the trunk that adds quoted name <i> gets a Markdown reason that names it.
run_case() {
  ( gc_pr on on-lock "quoted$1"
    fx_gate 9 --dry-run
    grep -E '^- ' "$OUT" | grep -F "Markdown" | grep -qF "${quoted[$1]}" || fail "no Markdown reason names ${quoted[$1]}"
  ) || { echo "with the path: ${quoted[$1]}" >&2; exit 1; }
}
run_case 0
run_case 1
run_case 2
# no_md_case <trunk> <setting> <value> <path> <line>: with <setting>=<value> on main, a PR into the trunk that adds
# <path> gets the output line <line> and no Markdown reason.
no_md_case() {
  ( gc_pr "$1" "$1-lock" "$1-add"
    fx_gate 9 --dry-run
    expect_output "$5"
    ! grep -q Markdown "$OUT" || fail "the gate gave a Markdown reason for $4"
  ) || { echo "with $2=$3 and the path: $4" >&2; exit 1; }
}
no_md_case docs DOCS_DIR docs/ docs/x.md "GATE: WOULD MERGE into main"
no_md_case specs SPECS_DIR specs specs/x.md "touches the docs: specs/x.md"
no_md_case protected PROTECTED "'^notes/'" notes/x.md "touches protected paths: notes/x.md"
exit 0
