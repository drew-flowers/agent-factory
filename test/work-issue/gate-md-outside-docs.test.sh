#!/usr/bin/env bash
# The gate's rule for new Markdown outside DOCS_DIR (#176), past its acceptance tests. It flags a name with a quote,
# a backslash or a tab in it, though git quotes such names. It reads DOCS_DIR with a trailing slash as the same
# folder. A file that already has a reason, as one of the docs in a SPECS_DIR outside DOCS_DIR or as a protected
# path, gets no second one.
source "$(dirname "$0")/../lib/factory.sh"
tab="$(printf '\t')"
# run_case <path>: a PR into the trunk that adds <path> gets a Markdown reason that names it.
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    fx_pr_change 5 9 "$1" "Some text."
    fx_gate 9 --dry-run
    grep -E '^- ' "$OUT" | grep -F "Markdown" | grep -qF "$1" || fail "no Markdown reason names $1"
  ) || { echo "with the path: $1" >&2; exit 1; }
}
run_case 'a"b.md'
run_case 'back\slash.md'
run_case "notes/a${tab}b.md"
# no_md_case <setting> <value> <path> <line>: with <setting>=<value> on main, a PR into the trunk that adds <path>
# gets the output line <line> and no Markdown reason.
no_md_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_set main "$1" "$2"
    fx_pr 5 9
    fx_pr_change 5 9 "$3" "Some text."
    fx_gate 9 --dry-run
    expect_output "$4"
    ! grep -q Markdown "$OUT" || fail "the gate gave a Markdown reason for $3"
  ) || { echo "with $1=$2 and the path: $3" >&2; exit 1; }
}
no_md_case DOCS_DIR docs/ docs/x.md "GATE: WOULD MERGE into main"
no_md_case SPECS_DIR specs specs/x.md "touches the docs: specs/x.md"
no_md_case PROTECTED "'^notes/'" notes/x.md "touches protected paths: notes/x.md"
exit 0
